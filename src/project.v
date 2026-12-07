/*
 * Copyright (c) 2026 Rithika
 * SPDX-License-Identifier: Apache-2.0
 *
 * Gymnopedie synth: a tiny one-voice square-wave synthesizer.
 *
 *   Song mode (ui[7] = 1): plays the melody of Erik Satie's Gymnopedie No. 1
 *   (bars 5-39, public domain) and loops it.
 *
 *   Live mode (ui[7] = 0): ui[6:0] are seven note keys C D E F G A B.
 *   uio[0] = sharp, uio[1] = octave up, uio[2] = octave down.
 *
 *   Sound comes out of uo[7] and uio[7] (uio[6] is the inverted signal, so a
 *   piezo between uio[7] and uio[6] gets twice the voltage swing).
 *   uo[6:0] drive the 7-segment display with the letter of the note playing.
 */

`default_nettype none

module tt_um_chickenkatsudon_gymnopedie #(
    // Clock cycles per 1/16 of a beat. 500000 at 10 MHz = 0.8 s per beat (75 BPM).
    parameter TICK_CYCLES = 500000
) (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock (10 MHz)
    input  wire       rst_n     // reset_n - low to reset
);

  wire song_mode = ui_in[7];

  // ---------------------------------------------------------------------------
  // The song, stored as {note, beats}. note = semitones above C4 (0..23),
  // 31 = rest. beats = length in quarter notes.
  // ---------------------------------------------------------------------------
  localparam [5:0] SONG_LAST = 6'd60;

  reg [8:0] rom;
  reg [5:0] idx;
  always @(*) begin
    case (idx)
      6'd0 : rom = {5'd31, 4'd1 };  // R
      6'd1 : rom = {5'd18, 4'd1 };  // F#5
      6'd2 : rom = {5'd21, 4'd1 };  // A5
      6'd3 : rom = {5'd19, 4'd1 };  // G5
      6'd4 : rom = {5'd18, 4'd1 };  // F#5
      6'd5 : rom = {5'd13, 4'd1 };  // C#5
      6'd6 : rom = {5'd11, 4'd1 };  // B4
      6'd7 : rom = {5'd13, 4'd1 };  // C#5
      6'd8 : rom = {5'd14, 4'd1 };  // D5
      6'd9 : rom = {5'd9 , 4'd3 };  // A4
      6'd10: rom = {5'd6 , 4'd12};  // F#4
      6'd11: rom = {5'd31, 4'd1 };  // R
      6'd12: rom = {5'd18, 4'd1 };  // F#5
      6'd13: rom = {5'd21, 4'd1 };  // A5
      6'd14: rom = {5'd19, 4'd1 };  // G5
      6'd15: rom = {5'd18, 4'd1 };  // F#5
      6'd16: rom = {5'd13, 4'd1 };  // C#5
      6'd17: rom = {5'd11, 4'd1 };  // B4
      6'd18: rom = {5'd13, 4'd1 };  // C#5
      6'd19: rom = {5'd14, 4'd1 };  // D5
      6'd20: rom = {5'd9 , 4'd3 };  // A4
      6'd21: rom = {5'd13, 4'd3 };  // C#5
      6'd22: rom = {5'd18, 4'd3 };  // F#5
      6'd23: rom = {5'd4 , 4'd9 };  // E4
      6'd24: rom = {5'd9 , 4'd1 };  // A4
      6'd25: rom = {5'd11, 4'd1 };  // B4
      6'd26: rom = {5'd12, 4'd1 };  // C5
      6'd27: rom = {5'd16, 4'd1 };  // E5
      6'd28: rom = {5'd14, 4'd1 };  // D5
      6'd29: rom = {5'd11, 4'd1 };  // B4
      6'd30: rom = {5'd14, 4'd1 };  // D5
      6'd31: rom = {5'd12, 4'd1 };  // C5
      6'd32: rom = {5'd11, 4'd1 };  // B4
      6'd33: rom = {5'd14, 4'd5 };  // D5
      6'd34: rom = {5'd14, 4'd1 };  // D5
      6'd35: rom = {5'd16, 4'd1 };  // E5
      6'd36: rom = {5'd17, 4'd1 };  // F5
      6'd37: rom = {5'd19, 4'd1 };  // G5
      6'd38: rom = {5'd21, 4'd1 };  // A5
      6'd39: rom = {5'd12, 4'd1 };  // C5
      6'd40: rom = {5'd14, 4'd1 };  // D5
      6'd41: rom = {5'd16, 4'd1 };  // E5
      6'd42: rom = {5'd14, 4'd1 };  // D5
      6'd43: rom = {5'd11, 4'd1 };  // B4
      6'd44: rom = {5'd14, 4'd5 };  // D5
      6'd45: rom = {5'd14, 4'd1 };  // D5
      6'd46: rom = {5'd19, 4'd3 };  // G5
      6'd47: rom = {5'd18, 4'd3 };  // F#5
      6'd48: rom = {5'd11, 4'd1 };  // B4
      6'd49: rom = {5'd9 , 4'd1 };  // A4
      6'd50: rom = {5'd11, 4'd1 };  // B4
      6'd51: rom = {5'd13, 4'd1 };  // C#5
      6'd52: rom = {5'd14, 4'd1 };  // D5
      6'd53: rom = {5'd16, 4'd1 };  // E5
      6'd54: rom = {5'd13, 4'd1 };  // C#5
      6'd55: rom = {5'd14, 4'd1 };  // D5
      6'd56: rom = {5'd16, 4'd1 };  // E5
      6'd57: rom = {5'd6 , 4'd3 };  // F#4
      6'd58: rom = {5'd12, 4'd3 };  // C5
      6'd59: rom = {5'd14, 4'd6 };  // D5
      6'd60: rom = {5'd31, 4'd3 };  // R
      default: rom = {5'd31, 4'd1};
    endcase
  end

  wire [4:0] song_note  = rom[8:4];
  wire [3:0] song_beats = rom[3:0];
  wire       song_rest  = (song_note == 5'd31);

  // ---------------------------------------------------------------------------
  // Song timing: tick = 1/16 beat
  // ---------------------------------------------------------------------------
  reg [18:0] tick_cnt;
  reg [3:0]  sub;       // 1/16 beat counter
  reg [3:0]  beat;      // beats played of the current note
  wire       tick      = (tick_cnt == TICK_CYCLES - 1);
  wire       last_beat = (beat == song_beats - 4'd1);

  always @(posedge clk) begin
    if (!rst_n || !song_mode) begin
      tick_cnt <= 0;
      sub      <= 0;
      beat     <= 0;
      idx      <= 0;
    end else if (tick) begin
      tick_cnt <= 0;
      sub      <= sub + 4'd1;
      if (sub == 4'd15) begin
        if (last_beat) begin
          beat <= 0;
          idx  <= (idx == SONG_LAST) ? 6'd0 : idx + 6'd1;
        end else begin
          beat <= beat + 4'd1;
        end
      end
    end else begin
      tick_cnt <= tick_cnt + 1;
    end
  end

  // Short silence at the end of each note so repeated notes are heard separately
  wire song_gap = last_beat && (sub >= 4'd14);

  // ---------------------------------------------------------------------------
  // Live mode: highest pressed key wins
  // ---------------------------------------------------------------------------
  reg [3:0] key_semi;
  always @(*) begin
    casez (ui_in[6:0])
      7'b1??????: key_semi = 4'd11;  // B
      7'b01?????: key_semi = 4'd9;   // A
      7'b001????: key_semi = 4'd7;   // G
      7'b0001???: key_semi = 4'd5;   // F
      7'b00001??: key_semi = 4'd4;   // E
      7'b000001?: key_semi = 4'd2;   // D
      default:    key_semi = 4'd0;   // C
    endcase
  end
  wire       key_down  = |ui_in[6:0];
  wire [3:0] live_semi = key_semi + {3'b000, uio_in[0]};  // sharp (B# = 12 = next C)
  wire [1:0] live_oct  = (uio_in[1] && !uio_in[2]) ? 2'd2 :
                         (uio_in[2] && !uio_in[1]) ? 2'd0 : 2'd1;

  // ---------------------------------------------------------------------------
  // Pick the note that is playing: semitone (0..12) and octave (0=3, 1=4, 2=5)
  // ---------------------------------------------------------------------------
  wire       song_hi = (song_note >= 5'd12);
  wire [3:0] semi    = song_mode ? (song_hi ? song_note[3:0] - 4'd12 : song_note[3:0]) : live_semi;
  wire [1:0] oct     = song_mode ? (song_hi ? 2'd2 : 2'd1) : live_oct;
  wire       note_on = song_mode ? !song_rest : key_down;
  wire       gate    = note_on && !(song_mode && song_gap);

  // Half a wave period in clock cycles for octave 3, at 10 MHz
  reg [15:0] base_half;
  always @(*) begin
    case (semi)
      4'd0:  base_half = 16'd38223;  // C3  130.81 Hz
      4'd1:  base_half = 16'd36077;  // C#3
      4'd2:  base_half = 16'd34052;  // D3
      4'd3:  base_half = 16'd32141;  // D#3
      4'd4:  base_half = 16'd30337;  // E3
      4'd5:  base_half = 16'd28635;  // F3
      4'd6:  base_half = 16'd27027;  // F#3
      4'd7:  base_half = 16'd25511;  // G3
      4'd8:  base_half = 16'd24079;  // G#3
      4'd9:  base_half = 16'd22727;  // A3  220 Hz
      4'd10: base_half = 16'd21452;  // A#3
      4'd11: base_half = 16'd20248;  // B3
      default: base_half = 16'd19111;  // C4 (for B#)
    endcase
  end
  wire [15:0] half = base_half >> oct;

  // ---------------------------------------------------------------------------
  // Square wave oscillator
  // ---------------------------------------------------------------------------
  reg [15:0] tone_cnt;
  reg        sq;
  always @(posedge clk) begin
    if (!rst_n) begin
      tone_cnt <= 16'd1;
      sq       <= 1'b0;
    end else if (tone_cnt >= half) begin
      tone_cnt <= 16'd1;
      sq       <= ~sq;
    end else begin
      tone_cnt <= tone_cnt + 16'd1;
    end
  end

  wire audio = gate & sq;

  // ---------------------------------------------------------------------------
  // 7-segment display: letter of the note (segments g f e d c b a)
  // ---------------------------------------------------------------------------
  reg [6:0] seg;
  always @(*) begin
    case (semi)
      4'd0, 4'd1, 4'd12: seg = 7'b0111001;  // C
      4'd2, 4'd3:        seg = 7'b1011110;  // d
      4'd4:              seg = 7'b1111001;  // E
      4'd5, 4'd6:        seg = 7'b1110001;  // F
      4'd7, 4'd8:        seg = 7'b0111101;  // G
      4'd9, 4'd10:       seg = 7'b1110111;  // A
      default:           seg = 7'b1111100;  // b
    endcase
  end

  assign uo_out  = {audio, note_on ? seg : 7'b0000000};
  assign uio_out = {audio, gate & ~sq, 6'b000000};
  assign uio_oe  = 8'b1100_0000;

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, uio_in[7:3], 1'b0};

endmodule
