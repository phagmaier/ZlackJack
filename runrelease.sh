#!/bin/bash

zig build -Doptimize=ReleaseFast
cd zig-out/bin
./BlackJack /home/phagmaier/Desktop/Code/BlackJack/data.json

