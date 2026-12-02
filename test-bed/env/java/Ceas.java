/* Ceas for the virtual test bed: Ms = milliseconds (a 32-bit count, as on the phone), Asteapta = sleep. */
public final class Ceas {
  private Ceas() {}
  static final long t0 = System.currentTimeMillis();
  public static int Ms() { return (int) (System.currentTimeMillis() - t0); }
  public static void Asteapta(int ms) { try { Thread.sleep(Math.max(0, ms)); } catch (InterruptedException e) { } }
}
