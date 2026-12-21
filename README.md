# Weight-Stationary Systolic Array

Parameterized weight-stationary systolic array in SystemVerilog using AXI4-Stream interface, verified with a class based SystemVerilog testbench. Example application for image edge detection algorithm (Sobel-Feldman).

## Design

Post-synthesis (Artix-7): **18 DSP48E1s, 31 LUTs, 226 FFs**, **100 MHz** (+4.95 ns slack).

## Sobel-Feldman Algorithm for Edge Detection

| Input | RTL Output | OpenCV Reference |
| :---: | :---: | :---: |
| ![Input](py/input.jpg) | ![RTL Output](py/out.jpg) | ![Reference](py/reference.jpg) |
