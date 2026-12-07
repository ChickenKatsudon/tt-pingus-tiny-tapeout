// Audio preview: simulates the chip with Verilator and writes a WAV file of song mode.
// Build: verilator --cc -O3 --exe --build --top-module tt_um_chickenkatsudon_gymnopedie \
//          --prefix Vtt_um_chickenkatsudon_gymnopedie ../src/project.v audio_preview.cpp -o preview
// Run:   ./obj_dir/preview 90 gymnopedie.wav   (seconds to record, output file)
#include "Vtt_um_chickenkatsudon_gymnopedie.h"
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <vector>
#include <cmath>
int main(int argc, char** argv) {
  const double CLK = 10e6, SR = 44100;
  const double seconds = atof(argv[1]);
  auto* t = new Vtt_um_chickenkatsudon_gymnopedie;
  t->ena = 1; t->ui_in = 0; t->uio_in = 0; t->rst_n = 0;
  for (int i = 0; i < 20; i++) { t->clk = 0; t->eval(); t->clk = 1; t->eval(); }
  t->rst_n = 1; t->ui_in = 0x80;  // song switch on
  std::vector<int16_t> out;
  uint64_t cyc = 0; double acc = 0; int n = 0; double next = CLK / SR;
  uint64_t total = (uint64_t)(seconds * CLK);
  for (; cyc < total; cyc++) {
    t->clk = 0; t->eval(); t->clk = 1; t->eval();
    acc += (t->uo_out >> 7) & 1; n++;
    if (cyc + 1 >= next) {
      double v = acc / n;  // box filter = average over the sample period
      out.push_back((int16_t)(v * 12000));
      acc = 0; n = 0; next += CLK / SR;
    }
  }
  // remove DC with a gentle high-pass, write WAV
  double prev_in = 0, prev_out = 0;
  for (auto& s : out) { double x = s; double y = 0.999 * (prev_out + x - prev_in); prev_in = x; prev_out = y; s = (int16_t)y; }
  FILE* f = fopen(argv[2], "wb");
  uint32_t dsz = out.size() * 2, rsz = 36 + dsz, fmt = 16, sr = SR, br = SR * 2; uint16_t pcm = 1, ch = 1, ba = 2, bits = 16;
  fwrite("RIFF", 1, 4, f); fwrite(&rsz, 4, 1, f); fwrite("WAVEfmt ", 1, 8, f); fwrite(&fmt, 4, 1, f);
  fwrite(&pcm, 2, 1, f); fwrite(&ch, 2, 1, f); fwrite(&sr, 4, 1, f); fwrite(&br, 4, 1, f); fwrite(&ba, 2, 1, f); fwrite(&bits, 2, 1, f);
  fwrite("data", 1, 4, f); fwrite(&dsz, 4, 1, f); fwrite(out.data(), 2, out.size(), f); fclose(f);
  printf("%zu samples\n", out.size());
}
