# Wiring

Pin numbers come from `firmware/src/config.h.example` (source of truth). If you change a pin there, change it here.

## Power path

```
INIU P512 bank (USB-C)
  └─ power switch, 20 mm rocker (on USB-C VBUS)
       └─ USB-C PD trigger, set to 12V
       └─ inline fuse, 3A blade (on +12V, right after the trigger)
            ├─ L298N +12V / GND   ── 1000µF ≥25V electrolytic across +12V/GND at the L298N terminals
            └─ LM2596 IN+ / IN-   ── OUT set to 5.0V ── ESP32 5V/VIN + GND
```

| From | To | Wire | Notes |
|---|---|---|---|
| Bank USB-C | Power switch | USB-C cable, cut | Only VBUS goes through the switch; GND and CC stay straight through so PD still negotiates. Rocker rated ≥3A DC, in `switch_mount` |
| Power switch | PD trigger | USB-C cable | Trigger set to 12V (bank gives 12V at max 1.67A); renegotiates each time the switch turns on |
| PD trigger + | Fuse | 20 AWG | 3A fuse, as close to the trigger as possible |
| Fuse | L298N +12V | 20 AWG | |
| Fuse | LM2596 IN+ | 22 AWG | |
| PD trigger − | L298N GND | 20 AWG | |
| PD trigger − | LM2596 IN− | 22 AWG | |
| 1000µF cap + / − | L298N +12V / GND | short legs | Watch polarity; absorbs motor start spikes so the bank doesn't cut out |
| LM2596 OUT+ | ESP32 5V/VIN | 22 AWG | Set 5.0V with a multimeter **before** connecting the ESP32 |
| LM2596 OUT− | ESP32 GND | 22 AWG | |
| L298N GND | ESP32 GND | 22 AWG | Logic reference for the IN/EN signals |
| L298N OUT1/OUT2 | Left motor | 20 AWG | Swap to reverse direction |
| L298N OUT3/OUT4 | Right motor | 20 AWG | Swap to reverse direction |

- **Shared ground:** PD trigger −, L298N GND, LM2596 IN−/OUT− and ESP32 GND are all one net.
- L298N 5V jumper stays **on**; leave its +5V terminal unconnected (two 5V sources would fight).
- Remove the ENA/ENB jumper caps so PWM controls speed.
- Firmware ramps PWM (`MOTOR_ACCEL_STEP`) to keep start current under the bank's limit.

## ESP32 pins

| Define | GPIO | Connects to |
|---|---|---|
| PIN_ENA | 1 | L298N ENA (left PWM) |
| PIN_IN1 | 14 | L298N IN1 (left dir 1) |
| PIN_IN2 | 21 | L298N IN2 (left dir 2) |
| PIN_ENB | 47 | L298N ENB (right PWM) |
| PIN_IN3 | 41 | L298N IN3 (right dir 1) |
| PIN_IN4 | 42 | L298N IN4 (right dir 2) |
| PIN_CAM_PWDN | 38 | Camera PWDN |
| PIN_CAM_RESET | -1 | Not wired (software reset) |
| PIN_CAM_XCLK | 15 | Camera XCLK |
| PIN_CAM_SIOD | 4 | Camera SDA |
| PIN_CAM_SIOC | 5 | Camera SCL |
| PIN_CAM_D7 | 16 | Camera Y9 |
| PIN_CAM_D6 | 17 | Camera Y8 |
| PIN_CAM_D5 | 18 | Camera Y7 |
| PIN_CAM_D4 | 12 | Camera Y6 |
| PIN_CAM_D3 | 10 | Camera Y5 |
| PIN_CAM_D2 | 8 | Camera Y4 |
| PIN_CAM_D1 | 9 | Camera Y3 |
| PIN_CAM_D0 | 11 | Camera Y2 |
| PIN_CAM_VSYNC | 6 | Camera VSYNC |
| PIN_CAM_HREF | 7 | Camera HREF |
| PIN_CAM_PCLK | 13 | Camera PCLK |
| PIN_LED | 2 | Built-in LED |

The camera pins are on-board traces on the FORIOT ESP32-S3 board; only the six L298N signals and power need wires.
