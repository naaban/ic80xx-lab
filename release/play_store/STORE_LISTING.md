# 80xx IC Lab — Google Play Store Listing

Package: `com.nortons.a8051microcontroller` (en-US)

## Title (max 30 chars)
```text
80xx IC Lab
```

## Short Description (max 80 chars)
```text
8051 microcontroller simulator, DIP-40 pinout, UART, timers & logic analyzer
```

## Full Description (max 4000 chars)
```text
80xx IC Lab is an offline-first electronics workbench for learning, debugging, and simulating the Intel 8051 / MCS-51 microcontroller family (8051, 8052, AT89S51, and ROMless 8031) — designed for students, embedded engineers, and hardware hobbyists.

KEY SIMULATION MODES
• ASM Step Debugger & Virtual Port Bench: Write or load 8051 assembly, step instruction-by-instruction, track PC/ACC/B/SP/DPTR and PSW flags (CY, AC, OV, P), inspect IRAM (highlighting bit-addressable 20H–2FH), and drive a live virtual 8-LED bar with active-LOW sink vs active-HIGH source and Port 0 open-drain pull-up warnings.
• Timer / Counter Lab: Toggle TMOD and TCON bits interactively across Modes 0–3, step machine cycles, trigger external T0 pulses, observe auto-reload overflows, and check GATE blocking conditions.
• UART & Baud Rate Lab: Compare 11.0592 MHz (0.00% error) against 12 MHz / 16 MHz / 24 MHz crystals, visualize real 8N1 TX waveforms, and catch framing-error risks (> 2%).
• Interrupt Priority Lab: Toggle IE/IP registers, inject INT0#, TF0, INT1#, TF1, and UART pulses, observe 2-level priority preemption and vector jumps, and see why RET breaks ISR nesting vs RETI.
• Bus Timing Logic Analyzer: Inspect XTAL2, ALE, PSEN#, RD#, WR#, AD0–AD7, and A8–A15 waveforms across 12 T-states with a tappable cursor — including EA#=0 ROMless 8031 fetches and MOVX skipped ALE pulses.

LEARNING & HARDWARE TOOLS
• Interactive DIP-40 Pinout Explorer (8051 / 8052 / AT89S51 / 8031) with electrical types and common wiring-mistake tips.
• Internal Architecture Explorer, searchable MCS-51 ISA Reference, and 12-question debugging quiz with explanations.
• Hardware Design Calculators: DJNZ nested delay-loop generator (copy-ready ASM), THx:TLx timer reload solver, active-HIGH RC power-on reset & crystal load cap, AT89C51 LED sink current budget, and byte/bit addressability converter.
• 10 curated bench scenarios including intentional hardware-fault demos, plus local saved experiment snapshots.

Runs 100% offline with light and OLED dark bench themes. Educational simulator — always verify ratings and timing against official manufacturer datasheets before building real hardware.
```

## Store Website
```text
https://80xx-lab.web.app
```
