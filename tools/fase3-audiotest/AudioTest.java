import android.media.*;

public class AudioTest {
    public static void main(String[] a) throws Exception {
        android.os.Looper.prepareMainLooper();
        Class.forName("android.app.ActivityThread").getMethod("systemMain").invoke(null);
        final int sr = 44100;
        final int secs = a.length > 0 ? Integer.parseInt(a[0]) : 4;
        final boolean play = a.length < 2 || !a[1].equals("rec");
        final short[] tone = new short[sr * secs];
        for (int i = 0; i < tone.length; i++)
            tone[i] = (short) (12000 * Math.sin(2 * Math.PI * 1000 * i / sr));

        int rmin = AudioRecord.getMinBufferSize(sr, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT);
        AudioRecord rec = new AudioRecord(MediaRecorder.AudioSource.MIC, sr,
                AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, Math.max(rmin, sr));
        System.out.println("AudioRecord state=" + rec.getState());
        final AudioTrack tr = new AudioTrack(AudioManager.STREAM_MUSIC, sr,
                AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT, tone.length * 2, AudioTrack.MODE_STATIC);
        tr.write(tone, 0, tone.length);
        System.out.println("AudioTrack state=" + tr.getState());

        short[] buf = new short[sr * (secs + 1)];
        rec.startRecording();
        System.out.println("recordingState=" + rec.getRecordingState());
        Thread.sleep(300);
        if (play) tr.play();
        int n = 0;
        while (n < buf.length) {
            int r = rec.read(buf, n, Math.min(4096, buf.length - n));
            if (r <= 0) { System.out.println("read err " + r); break; }
            n += r;
        }
        rec.stop(); tr.stop(); rec.release(); tr.release();

        // RMS total y energía Goertzel a 1 kHz vs 700 Hz (referencia)
        double rms = 0; int peak = 0;
        for (int i = 0; i < n; i++) { rms += buf[i] * (double) buf[i]; peak = Math.max(peak, Math.abs(buf[i])); }
        rms = Math.sqrt(rms / Math.max(1, n));
        System.out.println("samples=" + n + " rms=" + String.format("%.1f", rms) + " peak=" + peak);
        System.out.println("goertzel1k=" + String.format("%.1f", g(buf, n, sr, 1000))
                + " goertzel700=" + String.format("%.1f", g(buf, n, sr, 700))
                + " goertzel1300=" + String.format("%.1f", g(buf, n, sr, 1300)));
        java.io.FileOutputStream f = new java.io.FileOutputStream("/data/local/tmp/mic.raw");
        byte[] b = new byte[n * 2];
        for (int i = 0; i < n; i++) { b[2 * i] = (byte) buf[i]; b[2 * i + 1] = (byte) (buf[i] >> 8); }
        f.write(b); f.close();
    }

    static double g(short[] x, int n, int sr, double f) {
        double w = 2 * Math.PI * f / sr, c = 2 * Math.cos(w), s1 = 0, s2 = 0;
        for (int i = 0; i < n; i++) { double s = x[i] + c * s1 - s2; s2 = s1; s1 = s; }
        return Math.sqrt(s1 * s1 + s2 * s2 - c * s1 * s2) / n;
    }
}
