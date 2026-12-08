# Mosquitto for QNX

The Mosquitto MQTT broker, ported to run natively on QNX 8.0, built for the QNX Global Hackathon.

Mosquitto is the open-source MQTT broker the IoT world already runs. This repository holds the porting layer and QNX build files that bring it to QNX systems, verified with the upstream test suite on the QNX target, with throughput and latency measured on QNX against Linux.

Mosquitto itself is developed upstream at https://github.com/eclipse-mosquitto/mosquitto and remains under its upstream licence. The porting work in this repository is MIT licensed.

Build and run instructions land with the first working build. See SPEC.md for the design.
