#include <Arduino.h>
#include <WiFi.h>
#include <AsyncUDP.h>
#include <esp_camera.h>
#include <esp_http_server.h>
#include <ArduinoJson.h>
#include <mbedtls/base64.h>
#include <ESPmDNS.h>
#include <esp_task_wdt.h>

#include "config.h"
#include "ramp.h"

#ifndef MOTOR_ACCEL_STEP
#error "MOTOR_ACCEL_STEP missing from config.h; copy it from config.h.example"
#endif

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------
static const uint16_t UDP_PORT          = 4210;
static const uint16_t HTTP_PORT         = 80;
static const uint16_t HEALTH_PORT       = 81;     // separate server: /stream blocks port 80's worker
static const uint16_t HEARTBEAT_PORT    = 4211;   // UDP broadcast to the laptop
static const uint32_t HEARTBEAT_MS      = 1000;
static const uint32_t WIFI_RESTART_MS   = 60000;  // reboot if WiFi is down this long
static const uint8_t  CAM_FAIL_RESTART  = 10;     // reboot after N consecutive frame failures
static const uint32_t WDT_TIMEOUT_S     = 10;
static const uint32_t LED_OK_MS         = 500;    // slow blink: WiFi connected (or AP up)
static const uint32_t LED_DOWN_MS       = 100;    // fast blink: WiFi down
static const char    *HOSTNAME          = "trashcam";
static const uint8_t  LEDC_RESOLUTION  = 8;    // 0-255
static const uint32_t LEDC_FREQ        = 5000;
static const uint8_t  LEDC_CH_ENA      = 0;
static const uint8_t  LEDC_CH_ENB      = 1;

// Motors stop if no UDP command arrives within this window. Senders must
// repeat commands faster than this (motor_node sends at 20 Hz).
static const uint32_t CMD_TIMEOUT_MS   = 300;
// Upper bound for the serial MOTOR test command's duration.
static const uint32_t SERIAL_MOTOR_MAX_MS = 5000;

#ifndef WIFI_AP_SSID
#define WIFI_AP_SSID "trashcan-bot"
#endif
#ifndef WIFI_AP_PASS
#define WIFI_AP_PASS "trashcan123"
#endif
#ifndef WIFI_CONNECT_TIMEOUT_MS
#define WIFI_CONNECT_TIMEOUT_MS 15000
#endif

// ---------------------------------------------------------------------------
// Globals
// ---------------------------------------------------------------------------
AsyncUDP udp;

// Latest command and the time it expires. Written by the UDP callback and
// the serial handler, read by motorTask; guarded by cmdMux.
static int16_t  cmdLeft       = 0;
static int16_t  cmdRight      = 0;
static uint32_t cmdDeadlineMs = 0;
static portMUX_TYPE cmdMux    = portMUX_INITIALIZER_UNLOCKED;

httpd_handle_t streamHttpd = NULL;
httpd_handle_t healthHttpd = NULL;

volatile uint32_t lastCmdMs    = 0;   // millis() of last valid UDP command
volatile uint32_t framesServed = 0;
volatile uint8_t  camFailures  = 0;
uint32_t wifiDownSince = 0;

// ---------------------------------------------------------------------------
// Motor control
// ---------------------------------------------------------------------------
void setMotor(uint8_t in1, uint8_t in2, uint8_t ledcCh, int16_t speed) {
    speed = constrain(speed, -255, 255);
    if (speed > 0) {
        digitalWrite(in1, HIGH);
        digitalWrite(in2, LOW);
        ledcWrite(ledcCh, (uint8_t)speed);
    } else if (speed < 0) {
        digitalWrite(in1, LOW);
        digitalWrite(in2, HIGH);
        ledcWrite(ledcCh, (uint8_t)(-speed));
    } else {
        digitalWrite(in1, LOW);
        digitalWrite(in2, LOW);
        ledcWrite(ledcCh, 0);
    }
}

void applyMotors(int16_t left, int16_t right) {
    setMotor(PIN_IN1, PIN_IN2, LEDC_CH_ENA, left);
    setMotor(PIN_IN3, PIN_IN4, LEDC_CH_ENB, right);
}

void setCommand(int16_t left, int16_t right, uint32_t holdMs) {
    portENTER_CRITICAL(&cmdMux);
    cmdLeft       = constrain(left, -255, 255);
    cmdRight      = constrain(right, -255, 255);
    cmdDeadlineMs = millis() + holdMs;
    portEXIT_CRITICAL(&cmdMux);
}

// Sole owner of the motor pins. Applies the latest command, or stops the
// motors once it expires, so a dropped link or dead laptop can't leave the
// robot driving on its last command.
void motorTask(void *pvParameters) {
    (void)pvParameters;
    int16_t appliedL = 0, appliedR = 0;
    bool timedOut = true;
    for (;;) {
        portENTER_CRITICAL(&cmdMux);
        int16_t  l        = cmdLeft;
        int16_t  r        = cmdRight;
        uint32_t deadline = cmdDeadlineMs;
        portEXIT_CRITICAL(&cmdMux);

        bool expired = (int32_t)(millis() - deadline) >= 0;
        if (expired) { l = 0; r = 0; }
        if (expired && !timedOut && (appliedL || appliedR)) {
            Serial.println("FAILSAFE: command timeout, motors stopped");
        }
        timedOut = expired;

        // Ramp toward the command (stops too) to limit current spikes and tipping.
        int16_t nextL = ramp(appliedL, l, MOTOR_ACCEL_STEP);
        int16_t nextR = ramp(appliedR, r, MOTOR_ACCEL_STEP);
        if (nextL != appliedL || nextR != appliedR) {
            applyMotors(nextL, nextR);
            appliedL = nextL;
            appliedR = nextR;
        }
        vTaskDelay(pdMS_TO_TICKS(10));
    }
}

// ---------------------------------------------------------------------------
// Camera init
// ---------------------------------------------------------------------------
bool initCamera() {
    camera_config_t config;
    config.ledc_channel = LEDC_CHANNEL_2;
    config.ledc_timer   = LEDC_TIMER_1;
    config.pin_d0       = PIN_CAM_D0;
    config.pin_d1       = PIN_CAM_D1;
    config.pin_d2       = PIN_CAM_D2;
    config.pin_d3       = PIN_CAM_D3;
    config.pin_d4       = PIN_CAM_D4;
    config.pin_d5       = PIN_CAM_D5;
    config.pin_d6       = PIN_CAM_D6;
    config.pin_d7       = PIN_CAM_D7;
    config.pin_xclk     = PIN_CAM_XCLK;
    config.pin_pclk     = PIN_CAM_PCLK;
    config.pin_vsync    = PIN_CAM_VSYNC;
    config.pin_href     = PIN_CAM_HREF;
    config.pin_sccb_sda = PIN_CAM_SIOD;
    config.pin_sccb_scl = PIN_CAM_SIOC;
    config.pin_pwdn     = PIN_CAM_PWDN;
    config.pin_reset    = PIN_CAM_RESET;
    config.xclk_freq_hz = 20000000;
    config.pixel_format = PIXFORMAT_JPEG;
    config.frame_size   = FRAMESIZE_VGA;
    config.jpeg_quality = 12;
    config.fb_count     = 2;
    config.fb_location  = CAMERA_FB_IN_PSRAM;
    config.grab_mode    = CAMERA_GRAB_LATEST;

    esp_err_t err = esp_camera_init(&config);
    if (err != ESP_OK) {
        Serial.printf("Camera init failed: 0x%x\n", err);
        return false;
    }
    return true;
}

// ---------------------------------------------------------------------------
// MJPEG stream handler
// ---------------------------------------------------------------------------
#define PART_BOUNDARY "123456789000000000000987654321"
static const char *STREAM_CONTENT_TYPE = "multipart/x-mixed-replace;boundary=" PART_BOUNDARY;
static const char *STREAM_BOUNDARY     = "\r\n--" PART_BOUNDARY "\r\n";
static const char *STREAM_PART         = "Content-Type: image/jpeg\r\nContent-Length: %u\r\n\r\n";

static esp_err_t streamHandler(httpd_req_t *req) {
    camera_fb_t *fb = NULL;
    esp_err_t res = ESP_OK;
    char partBuf[64];

    httpd_resp_set_type(req, STREAM_CONTENT_TYPE);
    httpd_resp_set_hdr(req, "Access-Control-Allow-Origin", "*");

    while (true) {
        fb = esp_camera_fb_get();
        if (!fb) {
            Serial.println("Camera capture failed");
            if (++camFailures >= CAM_FAIL_RESTART) ESP.restart();
            res = ESP_FAIL;
            break;
        }

        size_t hlen = snprintf(partBuf, sizeof(partBuf), STREAM_PART, fb->len);
        res = httpd_resp_send_chunk(req, STREAM_BOUNDARY, strlen(STREAM_BOUNDARY));
        if (res == ESP_OK)
            res = httpd_resp_send_chunk(req, partBuf, hlen);
        if (res == ESP_OK)
            res = httpd_resp_send_chunk(req, (const char *)fb->buf, fb->len);

        esp_camera_fb_return(fb);
        fb = NULL;

        if (res != ESP_OK) break;
        camFailures = 0;
        framesServed++;
    }
    return res;
}

void startStreamServer() {
    httpd_config_t config = HTTPD_DEFAULT_CONFIG();
    config.server_port = HTTP_PORT;
    config.ctrl_port   = 32768;

    httpd_uri_t streamUri = {
        .uri      = "/stream",
        .method   = HTTP_GET,
        .handler  = streamHandler,
        .user_ctx = NULL
    };

    if (httpd_start(&streamHttpd, &config) == ESP_OK) {
        httpd_register_uri_handler(streamHttpd, &streamUri);
        Serial.println("Stream server started on /stream");
    }
}

// ---------------------------------------------------------------------------
// /health endpoint (own server so an open /stream can't starve it)
// ---------------------------------------------------------------------------
bool wifiUp() {
    return WiFi.getMode() == WIFI_AP || WiFi.status() == WL_CONNECTED;
}

IPAddress currentIP() {
    return WiFi.getMode() == WIFI_AP ? WiFi.softAPIP() : WiFi.localIP();
}

void healthJson(char *buf, size_t n) {
    snprintf(buf, n,
        "{\"uptime_s\":%lu,\"rssi\":%d,\"ip\":\"%s\",\"heap\":%u,"
        "\"psram\":%u,\"frames\":%lu,\"cam_failures\":%u,\"cmd_age_ms\":%lu}",
        (unsigned long)(millis() / 1000), WiFi.RSSI(),
        currentIP().toString().c_str(),
        (unsigned)ESP.getFreeHeap(), (unsigned)ESP.getFreePsram(),
        (unsigned long)framesServed, (unsigned)camFailures,
        (unsigned long)(millis() - lastCmdMs));
}

static esp_err_t healthHandler(httpd_req_t *req) {
    char buf[256];
    healthJson(buf, sizeof(buf));
    httpd_resp_set_type(req, "application/json");
    return httpd_resp_send(req, buf, HTTPD_RESP_USE_STRLEN);
}

void startHealthServer() {
    httpd_config_t config = HTTPD_DEFAULT_CONFIG();
    config.server_port = HEALTH_PORT;
    config.ctrl_port   = 32769;

    httpd_uri_t healthUri = {
        .uri = "/health", .method = HTTP_GET, .handler = healthHandler, .user_ctx = NULL
    };
    if (httpd_start(&healthHttpd, &config) == ESP_OK) {
        httpd_register_uri_handler(healthHttpd, &healthUri);
        Serial.printf("Health server started on :%d/health\n", HEALTH_PORT);
    }
}

// ---------------------------------------------------------------------------
// FreeRTOS task: LED heartbeat
// ---------------------------------------------------------------------------
void heartbeatTask(void *pvParameters) {
    (void)pvParameters;
    pinMode(PIN_LED, OUTPUT);
    for (;;) {
        digitalWrite(PIN_LED, !digitalRead(PIN_LED));
        vTaskDelay(pdMS_TO_TICKS(wifiUp() ? LED_OK_MS : LED_DOWN_MS));
    }
}

// ---------------------------------------------------------------------------
// UDP command handler
// ---------------------------------------------------------------------------
void onUdpPacket(AsyncUDPPacket &packet) {
    // Parse JSON: {"l": <int>, "r": <int>}
    JsonDocument doc;
    DeserializationError err = deserializeJson(doc, packet.data(), packet.length());
    if (err) return;

    setCommand(doc["l"] | 0, doc["r"] | 0, CMD_TIMEOUT_MS);
    lastCmdMs = millis();
}

// ---------------------------------------------------------------------------
// WiFi: join WIFI_SSID, or host our own AP if that doesn't work (e.g. guest
// networks with client isolation, which block UDP/HTTP between devices).
// ---------------------------------------------------------------------------
static volatile int lastDisconnectReason = 0;

static const char *disconnectReasonName(int r) {
    switch (r) {
        case WIFI_REASON_AUTH_EXPIRE:              return "AUTH_EXPIRE";
        case WIFI_REASON_AUTH_FAIL:                return "AUTH_FAIL (wrong password?)";
        case WIFI_REASON_ASSOC_FAIL:               return "ASSOC_FAIL";
        case WIFI_REASON_4WAY_HANDSHAKE_TIMEOUT:   return "4WAY_HANDSHAKE_TIMEOUT (wrong password?)";
        case WIFI_REASON_HANDSHAKE_TIMEOUT:        return "HANDSHAKE_TIMEOUT (wrong password?)";
        case WIFI_REASON_NO_AP_FOUND:              return "NO_AP_FOUND";
        case WIFI_REASON_BEACON_TIMEOUT:           return "BEACON_TIMEOUT";
        case WIFI_REASON_ASSOC_LEAVE:              return "ASSOC_LEAVE";
        case WIFI_REASON_CONNECTION_FAIL:          return "CONNECTION_FAIL";
        default:                                   return "other";
    }
}

void startWifi() {
    WiFi.onEvent([](WiFiEvent_t, WiFiEventInfo_t info) {
        lastDisconnectReason = info.wifi_sta_disconnected.reason;
        Serial.printf("\nWIFI_DISCONNECT reason=%d %s\n", lastDisconnectReason,
                      disconnectReasonName(lastDisconnectReason));
    }, ARDUINO_EVENT_WIFI_STA_DISCONNECTED);

    WiFi.mode(WIFI_STA);
    WiFi.setHostname(HOSTNAME);
    WiFi.setAutoReconnect(true);
    WiFi.begin(WIFI_SSID, WIFI_PASS);
    Serial.printf("Connecting to %s", WIFI_SSID);
    uint32_t start = millis();
    while (WiFi.status() != WL_CONNECTED && millis() - start < WIFI_CONNECT_TIMEOUT_MS) {
        delay(500);
        Serial.print(".");
    }
    if (WiFi.status() == WL_CONNECTED) {
        Serial.printf("\nConnected! IP: %s\n", WiFi.localIP().toString().c_str());
        // Modem sleep adds 100-200ms latency spikes, close to CMD_TIMEOUT_MS.
        WiFi.setSleep(false);
        return;
    }

    Serial.printf("\nWIFI_FAIL status=%d last_reason=%d %s\n", WiFi.status(),
                  lastDisconnectReason, disconnectReasonName(lastDisconnectReason));
    Serial.printf("Could not join %s, starting AP \"%s\"\n", WIFI_SSID, WIFI_AP_SSID);
    WiFi.disconnect(true);
    WiFi.mode(WIFI_AP);
    if (WiFi.softAP(WIFI_AP_SSID, WIFI_AP_PASS)) {
        Serial.printf("AP up. IP: %s\n", WiFi.softAPIP().toString().c_str());
    } else {
        Serial.println("AP start failed (password must be 8+ chars)");
    }
}

// ---------------------------------------------------------------------------
// Setup
// ---------------------------------------------------------------------------
void setup() {
    Serial.begin(115200);
    Serial.println("Trash Can Robot starting...");

    // Motor pins
    pinMode(PIN_IN1, OUTPUT);
    pinMode(PIN_IN2, OUTPUT);
    pinMode(PIN_IN3, OUTPUT);
    pinMode(PIN_IN4, OUTPUT);

    // LEDC PWM for motor enable pins
    ledcSetup(LEDC_CH_ENA, LEDC_FREQ, LEDC_RESOLUTION);
    ledcAttachPin(PIN_ENA, LEDC_CH_ENA);
    ledcSetup(LEDC_CH_ENB, LEDC_FREQ, LEDC_RESOLUTION);
    ledcAttachPin(PIN_ENB, LEDC_CH_ENB);

    applyMotors(0, 0);
    xTaskCreatePinnedToCore(motorTask, "motors", 3072, NULL, 3, NULL, 1);

    startWifi();

    // Camera
    if (!initCamera()) {
        Serial.println("FATAL: Camera init failed. Halting.");
        while (true) delay(1000);
    }

    // HTTP stream server
    if (MDNS.begin(HOSTNAME)) {
        MDNS.addService("http", "tcp", HTTP_PORT);
        Serial.printf("mDNS: %s.local\n", HOSTNAME);
    }

    startStreamServer();
    startHealthServer();

    // UDP listener
    if (udp.listen(UDP_PORT)) {
        Serial.printf("UDP listening on port %d\n", UDP_PORT);
        udp.onPacket(onUdpPacket);
    }

    // FreeRTOS tasks
    xTaskCreatePinnedToCore(heartbeatTask, "heartbeat", 2048, NULL, 1, NULL, 1);

    // Hardware watchdog on loop(): reboot if it ever stalls
    esp_task_wdt_init(WDT_TIMEOUT_S, true);
    esp_task_wdt_add(NULL);

    lastCmdMs = millis();
    Serial.println("Setup complete");
}

// ---------------------------------------------------------------------------
// Serial commands:
//   CAPTURE            — dumps one JPEG frame as base64 over serial
//   MOTOR <l> <r> [ms] — drives the motors (-255..255) for ms (default 1000,
//                        max 5000), then the failsafe stops them
//   STOP               — stops the motors immediately
//   SCAN               — lists visible 2.4 GHz networks
// ---------------------------------------------------------------------------
static String serialBuf;

const char *authName(wifi_auth_mode_t mode) {
    switch (mode) {
        case WIFI_AUTH_OPEN:            return "open";
        case WIFI_AUTH_WEP:             return "WEP";
        case WIFI_AUTH_WPA_PSK:         return "WPA";
        case WIFI_AUTH_WPA2_PSK:        return "WPA2";
        case WIFI_AUTH_WPA_WPA2_PSK:    return "WPA/WPA2";
        case WIFI_AUTH_WPA2_ENTERPRISE: return "WPA2-Enterprise";
        case WIFI_AUTH_WPA3_PSK:        return "WPA3";
        case WIFI_AUTH_WPA2_WPA3_PSK:   return "WPA2/WPA3";
        default:                        return "other";
    }
}

void handleScan() {
    // Scanning needs the station interface; keep the AP up if it's running.
    if (WiFi.getMode() == WIFI_AP) WiFi.mode(WIFI_AP_STA);
    int n = WiFi.scanNetworks();
    Serial.printf("SCAN_START %d\n", n);
    for (int i = 0; i < n; i++) {
        Serial.printf("%4d dBm  ch%-2d  %-16s  %s\n", WiFi.RSSI(i), WiFi.channel(i),
                      authName(WiFi.encryptionType(i)),
                      WiFi.SSID(i).length() ? WiFi.SSID(i).c_str() : "<hidden>");
    }
    Serial.println("SCAN_END");
    WiFi.scanDelete();
}

void handleMotorCommand(const String &args) {
    int l = 0, r = 0, ms = 1000;
    int n = sscanf(args.c_str(), "%d %d %d", &l, &r, &ms);
    if (n < 2) {
        Serial.println("MOTOR_ERR: usage MOTOR <l> <r> [ms]");
        return;
    }
    ms = constrain(ms, 0, (int)SERIAL_MOTOR_MAX_MS);
    setCommand(l, r, ms);
    Serial.printf("MOTOR_OK l=%d r=%d ms=%d\n", constrain(l, -255, 255),
                  constrain(r, -255, 255), ms);
}

void handleSerial() {
    while (Serial.available()) {
        char c = (char)Serial.read();
        if (c == '\n' || c == '\r') {
            serialBuf.trim();
            String upper = serialBuf;
            upper.toUpperCase();
            if (upper.startsWith("MOTOR ")) {
                handleMotorCommand(serialBuf.substring(6));
            } else if (upper == "SCAN") {
                handleScan();
            } else if (upper == "STOP") {
                setCommand(0, 0, 0);
                Serial.println("STOP_OK");
            } else if (upper == "CAPTURE") {
                camera_fb_t *fb = esp_camera_fb_get();
                if (!fb) {
                    Serial.println("CAPTURE_ERR: camera frame failed");
                } else {
                    size_t maxLen = ((fb->len + 2) / 3) * 4 + 1;
                    uint8_t *b64buf = (uint8_t *)malloc(maxLen);
                    if (!b64buf) {
                        Serial.println("CAPTURE_ERR: malloc failed");
                    } else {
                        size_t outLen = 0;
                        mbedtls_base64_encode(b64buf, maxLen, &outLen, fb->buf, fb->len);
                        Serial.println("FRAME_START");
                        // Send in 76-char chunks so serial buffers don't choke
                        for (size_t i = 0; i < outLen; i += 76) {
                            size_t chunkLen = min((size_t)76, outLen - i);
                            Serial.write(b64buf + i, chunkLen);
                            Serial.println();
                        }
                        Serial.println("FRAME_END");
                        free(b64buf);
                    }
                    esp_camera_fb_return(fb);
                }
            }
            serialBuf = "";
        } else {
            serialBuf += c;
        }
    }
}

// ---------------------------------------------------------------------------
// Loop (idle -- work is in FreeRTOS tasks and callbacks)
// ---------------------------------------------------------------------------
static uint32_t lastHbMs = 0;

void sendHeartbeat() {
    char buf[256];
    healthJson(buf, sizeof(buf));
    udp.broadcastTo((uint8_t *)buf, strlen(buf), HEARTBEAT_PORT);
}

void loop() {
    esp_task_wdt_reset();
    handleSerial();

    uint32_t now = millis();

    // WiFi recovery: auto-reconnect handles short drops; reboot on long ones.
    // Not in fallback-AP mode, where there is no station link to lose.
    // (motorTask already stops the motors once commands stop arriving.)
    if (wifiUp()) {
        wifiDownSince = 0;
    } else {
        if (wifiDownSince == 0) wifiDownSince = now;
        if (now - wifiDownSince > WIFI_RESTART_MS) ESP.restart();
    }

    if (wifiUp() && now - lastHbMs >= HEARTBEAT_MS) {
        lastHbMs = now;
        sendHeartbeat();
    }
    vTaskDelay(pdMS_TO_TICKS(10));
}
