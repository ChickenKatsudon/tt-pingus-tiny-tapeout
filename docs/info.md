## How it works

This chip is a tiny synthesizer with one voice. It makes sound by switching an output pin
on and off very fast (a *square wave*). How fast it switches sets the pitch: switching
440 times per second gives the note A4, the A above middle C.

Inside the chip:

- **A note table** holds the wave timing for the 12 notes of one octave (C to B). Higher
  octaves divide those numbers by 2 or 4, which doubles or quadruples the pitch.
- **An oscillator** counts clock ticks and flips the audio pin each time it reaches the
  number from the note table.
- **A song memory** holds the melody of Erik Satie's *Gymnopedie No. 1* (1888, public
  domain): bars 5 to 39, the whole first section, which is 58 notes and 3 rests. Each entry
  is a note and how many beats it lasts. A beat timer steps through the song at 75 beats
  per minute and loops back to the start at the end. Each note goes quiet for the last
  1/8 of a beat, so repeated notes sound separate.
- **A 7-segment decoder** shows the letter of the note that is playing (A, b, C, d, E, F, G).

There are two modes, chosen by switch `ui[7]`:

| `ui[7]` | Mode | What happens |
|---|---|---|
| 1 | Song | Plays Gymnopedie No. 1 from the start, and loops it. Flip back to 0 to stop. |
| 0 | Live | Switches `ui[0]` to `ui[6]` are keys C, D, E, F, G, A, B (C4 to B4). |

In live mode, if several keys are on, the highest one plays. Three extra inputs on the
bidirectional pins change the note:

| Pin | Effect |
|---|---|
| `uio[0]` | Sharp: plays the note a semitone higher (F becomes F#) |
| `uio[1]` | Octave up (C5 to B5) |
| `uio[2]` | Octave down (C3 to B3) |

The clock must be **10 MHz** for the notes to be in tune and the tempo to be right.

## How to test

1. Set the project clock to 10 MHz and reset the design.
2. Connect a speaker or piezo buzzer (see below) to the audio output.
3. Flip `ui[7]` on. After one beat of silence, the melody starts: F#, A, G, F#, C#, B, C#, D, A...
   The 7-segment display shows each note's letter.
4. Flip `ui[7]` off. Now flip `ui[0]` (C) on and you hear middle C. Try the other switches.
5. To play Gymnopedie yourself, you need F# and C#: turn on `uio[0]` (sharp) together with
   the F or C switch.

If you don't have extra wires for the `uio` pins, you can still play all the white keys
with the switches alone.

## External hardware

A speaker or piezo buzzer, connected to `uo[7]` (or `uio[7]`) and ground.

- **Piezo buzzer (easiest):** connect it between `uio[7]` and `uio[6]`. Those two pins are
  opposite to each other, so the piezo gets twice the voltage swing and sounds louder.
- **Small speaker:** do not connect it straight to the pin. Put a resistor of about 100 to
  220 ohms in series, or better, use a small amplifier module (or the Tiny Tapeout Audio Pmod
  on the `uio` header, which listens on `uio[7]`).

The decimal point of the 7-segment display is wired to `uo[7]`, so it glows faintly while a
note plays.
