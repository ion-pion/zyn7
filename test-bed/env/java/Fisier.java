import java.io.*;

/* Fisier for the virtual test bed: the same calls as Byz7's Fisier, on the files of the folder HOME
   (the environment variable OZ_HOME, or the current folder). A handle is a small number; -1 = no. */
public final class Fisier {
  private Fisier() {}
  static final int MAX = 64;
  static final InputStream[] in = new InputStream[MAX];
  static final OutputStream[] out = new OutputStream[MAX];

  static File file(char[] name) {
    int n = 0; while (n < name.length && name[n] != 0) n++;
    String home = System.getenv("OZ_HOME");
    return new File(home == null ? "." : home, new String(name, 0, n));
  }
  static int free() { for (int i = 0; i < MAX; i++) if (in[i] == null && out[i] == null) return i; return -1; }

  public static int Creeaza(char[] name) {
    int h = free(); if (h < 0) return -1;
    try { out[h] = new BufferedOutputStream(new FileOutputStream(file(name)), 65536); return h; }
    catch (IOException e) { return -1; }
  }
  public static int Deschide(char[] name) {
    int h = free(); if (h < 0) return -1;
    try { in[h] = new BufferedInputStream(new FileInputStream(file(name)), 65536); return h; }
    catch (IOException e) { return -1; }
  }
  public static int Citeste(int h) {
    if (h < 0 || h >= MAX || in[h] == null) return -1;
    try { return in[h].read(); } catch (IOException e) { return -1; }
  }
  public static void Scrie(int h, int b) {
    if (h < 0 || h >= MAX || out[h] == null) return;
    try { out[h].write(b & 255); } catch (IOException e) { }
  }
  public static void Gata(int h) {
    if (h < 0 || h >= MAX) return;
    try { if (in[h] != null) in[h].close(); if (out[h] != null) out[h].close(); } catch (IOException e) { }
    in[h] = null; out[h] = null;
  }
  public static void Sterge(char[] name) { file(name).delete(); }
}
