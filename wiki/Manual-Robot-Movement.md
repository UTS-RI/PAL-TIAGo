# Manual Robot Movement

Ways to move the PAL TIAGo Base (PMB-2) by hand or by remote control, from the quickest to the most precise.

## Overview

| Method | Effort | Precision | Best for |
|---|---|---|---|
| Pushing by hand | Lowest | Low | Moving the robot a short distance, e.g. out of the way |
| Web interface joystick | Low | Medium | Quick positioning and driving without extra equipment |
| Gamepad | Highest | Highest | Accurate, controlled driving |
| RViz (PAL advanced package) | Not available | n/a | n/a |

## 1. Pushing the robot by hand

The fastest and simplest method: just push the robot.

**Robot switched on**

1. Press the **emergency stop**.
2. Push the robot to the desired position.

**Robot switched off**

Even easier. When the robot is off, the brakes are not active, so the wheels turn freely.

Notes:

- Push slowly and keep control of the robot, it is heavy.
- Release the emergency stop after moving the robot, before you start driving it again.

## 2. Web interface joystick

The easiest way to drive the robot remotely. It needs no extra equipment, only a browser.

1. Connect to the robot network (see [Connecting to the Robot](Connecting-to-the-Robot.md)).
2. Open the robot's web interface in a browser: `http://192.168.10.122`
3. Use the joystick in the web interface to drive the robot.

Characteristics:

- Works without problems in most cases.
- Positioning and driving are a bit more difficult than with a gamepad, especially for fine movements.
- Good enough for most everyday tasks.

## 3. Gamepad

The best option for accurate driving, but it takes the most effort to set up.

- Gives the finest control over speed and direction.
- Recommended when you need precise positioning, for example in tight spaces.

> Setup details (pairing, connection, button mapping) are to be added here.

## 4. RViz with the advanced package

Controlling the robot from RViz is **not possible** in this setup. It requires the advanced package from PAL Robotics, which is a commercial package and not available here.

RViz can still be used to **visualize** the robot, the map and sensor data (see [Connecting to the Robot](Connecting-to-the-Robot.md)).

## Safety

- Keep the emergency stop within reach whenever the robot can move.
- Make sure the area around the robot is clear before driving.
- Drive slowly, especially when positioning in tight spaces or near people.
- Pushing the robot by hand: use the emergency stop first when the robot is switched on.
