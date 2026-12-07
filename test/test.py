# SPDX-FileCopyrightText: © 2026 Rithika
# SPDX-License-Identifier: Apache-2.0

import os

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge, Timer
from cocotb.utils import get_sim_time

CLK_NS = 100  # 10 MHz
GL_TEST = os.environ.get("GATES") == "yes"
# The testbench speeds the song up in RTL simulation (see tb.v).
TICK_CYCLES = 500000 if GL_TEST else 200
BEAT_CYCLES = 16 * TICK_CYCLES

SEMITONES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6,
             "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}

# 7-segment patterns (segments g f e d c b a) for the note letters
SEG = {"C": 0b0111001, "D": 0b1011110, "E": 0b1111001, "F": 0b1110001,
       "G": 0b0111101, "A": 0b1110111, "B": 0b1111100}

# Gymnopedie No. 1, bars 5-39: (note, beats). "R" is a rest.
SONG = [
    ("R", 1), ("F#5", 1), ("A5", 1), ("G5", 1), ("F#5", 1), ("C#5", 1), ("B4", 1),
    ("C#5", 1), ("D5", 1), ("A4", 3), ("F#4", 12),
    ("R", 1), ("F#5", 1), ("A5", 1), ("G5", 1), ("F#5", 1), ("C#5", 1), ("B4", 1),
    ("C#5", 1), ("D5", 1), ("A4", 3),
    ("C#5", 3), ("F#5", 3), ("E4", 9),
    ("A4", 1), ("B4", 1), ("C5", 1), ("E5", 1), ("D5", 1), ("B4", 1), ("D5", 1),
    ("C5", 1), ("B4", 1), ("D5", 5), ("D5", 1),
    ("E5", 1), ("F5", 1), ("G5", 1), ("A5", 1), ("C5", 1), ("D5", 1), ("E5", 1),
    ("D5", 1), ("B4", 1), ("D5", 5), ("D5", 1),
    ("G5", 3), ("F#5", 3), ("B4", 1), ("A4", 1), ("B4", 1), ("C#5", 1), ("D5", 1),
    ("E5", 1), ("C#5", 1), ("D5", 1), ("E5", 1), ("F#4", 3), ("C5", 3), ("D5", 6),
    ("R", 3),
]


def freq(note):
    """Frequency in Hz of a note name like 'F#5'."""
    name, octave = note[:-1], int(note[-1])
    midi = 12 * (octave + 1) + SEMITONES[name]
    return 440.0 * 2 ** ((midi - 69) / 12)


async def start(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_NS, unit="ns").start())
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)


async def wait_until(t_ns):
    """Wait until simulation time t_ns (rounded to a whole clock period)."""
    t_ns = int(round(t_ns / CLK_NS)) * CLK_NS
    now = get_sim_time("ns")
    if t_ns > now:
        await Timer(int(t_ns - now), unit="ns")


async def measure_hz(dut):
    """Time two rising edges of the sound output and return the frequency."""
    await RisingEdge(dut.audio)
    t0 = get_sim_time("ns")
    await RisingEdge(dut.audio)
    t1 = get_sim_time("ns")
    return 1e9 / (t1 - t0)


async def assert_silent(dut, cycles):
    for _ in range(cycles // 100):
        assert int(dut.audio.value) == 0, "expected silence"
        await ClockCycles(dut.clk, 100)


def check_hz(measured, note):
    expected = freq(note)
    error = abs(measured - expected) / expected
    assert error < 0.002, f"{note}: got {measured:.2f} Hz, expected {expected:.2f} Hz"


@cocotb.test()
async def test_live_mode(dut):
    """Each switch plays its note, with sharp and octave up/down."""
    await start(dut)

    dut._log.info("No keys pressed: silence and a blank display")
    await assert_silent(dut, 50000)
    assert int(dut.uo_out.value) == 0

    keys = ["C", "D", "E", "F", "G", "A", "B"]
    for bit, letter in enumerate(keys):
        dut.ui_in.value = 1 << bit
        await ClockCycles(dut.clk, 2)
        assert int(dut.uo_out.value) & 0x7F == SEG[letter], f"display for {letter}"
        hz = await measure_hz(dut)
        dut._log.info(f"key {letter}4: {hz:.2f} Hz")
        check_hz(hz, f"{letter}4")

    dut._log.info("Sharp, octave up and octave down")
    cases = [  # (ui_in, uio_in, expected note)
        (1 << 3, 0b001, "F#4"),
        (1 << 5, 0b010, "A5"),
        (1 << 0, 0b100, "C3"),
        (1 << 4, 0b011, "G#5"),
        (1 << 0, 0b110, "C4"),  # up + down cancel out
    ]
    for ui, uio, note in cases:
        dut.ui_in.value = ui
        dut.uio_in.value = uio
        hz = await measure_hz(dut)
        dut._log.info(f"{note}: {hz:.2f} Hz")
        check_hz(hz, note)

    dut._log.info("Highest key wins when several are pressed")
    dut.uio_in.value = 0
    dut.ui_in.value = 0b0100101  # C, E and A
    check_hz(await measure_hz(dut), "A4")

    dut._log.info("uio[6] is the inverted sound and uio[7:6] are outputs")
    assert int(dut.uio_oe.value) == 0xC0
    for _ in range(20):
        await ClockCycles(dut.clk, 997)
        out = int(dut.uio_out.value)
        assert (out >> 7) & 1 == int(dut.audio.value)
        assert (out >> 6) & 1 != (out >> 7) & 1

    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 2)
    await assert_silent(dut, 30000)


@cocotb.test(skip=GL_TEST)
async def test_song_mode(dut):
    """Song mode plays every note of the melody at the right pitch and time."""
    await start(dut)

    dut.ui_in.value = 0x80  # flip the song switch
    await ClockCycles(dut.clk, 1)
    t_start = get_sim_time("ns")

    beat = 0
    for i, (note, beats) in enumerate(SONG):
        note_start = t_start + beat * BEAT_CYCLES * CLK_NS
        # Wait until a tenth of a beat into the note
        target = note_start + BEAT_CYCLES * CLK_NS // 10
        await wait_until(target)
        if note == "R":
            await assert_silent(dut, BEAT_CYCLES // 2)
        else:
            letter = note[0]
            assert int(dut.uo_out.value) & 0x7F == SEG[letter], f"display for {note}"
            # Notes are too short in this sped-up simulation to time the sound
            # wave, so read the oscillator's half-period setting instead.
            # (Live mode test above checks the real sound output.)
            half = int(dut.user_project.half.value)
            check_hz(1e9 / (2 * half * CLK_NS), note)
            assert int(dut.uio_out.value) & 0xC0 != 0, f"{note} should be sounding"
        beat += beats
    dut._log.info(f"All {len(SONG)} events ({beat} beats) played correctly")

    # It loops back to the start: rest, then F#5
    await wait_until(t_start + (beat + 1.1) * BEAT_CYCLES * CLK_NS)
    check_hz(1e9 / (2 * int(dut.user_project.half.value) * CLK_NS), "F#5")

    dut._log.info("Flipping the switch off stops the song")
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 2)
    await assert_silent(dut, 30000)

    dut._log.info("Flipping it on again starts from the beginning (with a 1 beat rest)")
    dut.ui_in.value = 0x80
    await ClockCycles(dut.clk, 2)
    await assert_silent(dut, BEAT_CYCLES // 2)


@cocotb.test(skip=GL_TEST)
async def test_note_gap(dut):
    """Repeated notes (D5 D5) get a short silence between them."""
    await start(dut)
    dut.ui_in.value = 0x80
    await ClockCycles(dut.clk, 1)
    t_start = get_sim_time("ns")
    # Event 33 is D5 (5 beats) followed by event 34, D5 (1 beat)
    beat = sum(b for _, b in SONG[:34])
    gap_start = t_start + (beat * 16 - 2) * TICK_CYCLES * CLK_NS
    await wait_until(gap_start + CLK_NS * 10)
    await assert_silent(dut, 2 * TICK_CYCLES - 100)
    # ...and then the second D5 starts
    await ClockCycles(dut.clk, 200)
    assert int(dut.user_project.idx.value) == 34
