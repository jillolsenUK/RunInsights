import java.awt.*;
import java.awt.font.*;
import java.awt.geom.*;
import java.awt.image.*;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import javax.imageio.ImageIO;

/**
 * Turns the TTFs into Connect IQ bitmap fonts, one set per screen size, and draws the launcher icons.
 *
 * Usage, from the project folder: java tools/MakeFonts.java
 *
 * Glyph cells are trimmed to cap height so TEXT_JUSTIFY_VCENTER centres exactly. Every digit gets
 * the same width, so numbers don't shift sideways as they change.
 */
public class MakeFonts {
    static final int[] SIZES = {218, 240, 260, 280, 360, 390, 416, 454, 466};
    static final String NUM = "0123456789:.-";
    static final String TXT = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:.- ()/";
    static final String NUMBERS = "BarlowCondensed-SemiBold.ttf";
    static final String LABELS = "BarlowSemiCondensed-SemiBold.ttf";
    static final int PAD = 2; // room for round glyphs that overshoot the cap height and baseline
    static final FontRenderContext FRC = new FontRenderContext(null, true, true);

    // Cap height is a fraction of the screen. Stretch below 1 narrows the glyphs: Huge has to fit
    // 10:00 between heart rate and cadence at the same size as faster paces, and Large and Medium
    // have to fit two numbers side by side.
    record Spec(String id, String ttf, double cap, double stretch, String chars) {}

    static final Spec[] FONTS = {
        new Spec("Huge", NUMBERS, 0.160, 0.92, NUM),
        new Spec("Big", NUMBERS, 0.115, 1, NUM),
        new Spec("Large", NUMBERS, 0.100, 0.90, NUM),
        new Spec("Medium", NUMBERS, 0.082, 0.92, NUM),
        new Spec("Clock", LABELS, 0.053, 1, NUM),
        new Spec("Label", LABELS, 0.040, 1, TXT),
    };

    public static void main(String[] args) throws Exception {
        for (int size : SIZES) {
            Path out = Files.createDirectories(Path.of("resources-round-" + size + "x" + size, "fonts"));
            StringBuilder xml = new StringBuilder("<fonts>\n");
            for (Spec s : FONTS) {
                build(out, s, (int) Math.round(size * s.cap));
                xml.append("    <font id=\"" + s.id + "\" filename=\"" + s.id + ".fnt\" antialias=\"true\"/>\n");
            }
            Files.writeString(out.resolve("fonts.xml"), xml.append("</fonts>\n").toString());
        }
        icon("resources", 40);
        icon("resources-fenix847mm", 65);
    }

    static Font load(String ttf) throws Exception {
        return Font.createFont(Font.TRUETYPE_FONT, new File("tools/fonts/" + ttf));
    }

    static double advance(Font f, char c) {
        return f.createGlyphVector(FRC, "" + c).getGlyphMetrics(0).getAdvance();
    }

    static void build(Path out, Spec s, int cap) throws Exception {
        Font big = load(s.ttf).deriveFont(1000f);
        double capAt1000 = big.createGlyphVector(FRC, "H").getVisualBounds().getHeight();
        Font font = big.deriveFont((float) (cap * 1000 / capAt1000))
            .deriveFont(AffineTransform.getScaleInstance(s.stretch, 1));
        double digit = 0;
        for (char c = '0'; c <= '9'; c++) {
            digit = Math.max(digit, advance(font, c));
        }

        int height = cap + 2 * PAD;
        int width = 0;
        java.util.List<int[]> cells = new ArrayList<>(); // x, width, offset, advance
        java.util.List<Shape> shapes = new ArrayList<>();
        for (char c : s.chars.toCharArray()) {
            double own = advance(font, c);
            double adv = Character.isDigit(c) ? digit : own;
            Shape glyph = AffineTransform.getTranslateInstance((Math.round(adv) - own) / 2, 0)
                .createTransformedShape(font.createGlyphVector(FRC, "" + c).getOutline());
            Rectangle2D box = glyph.getBounds2D();
            if (c == '(' || c == ')' || c == '/') {
                // Brackets and slashes are taller than capitals, so shrink them to fit the cell.
                AffineTransform fit = AffineTransform.getTranslateInstance(box.getCenterX(), -cap / 2.0);
                fit.scale(1, (cap + PAD) / box.getHeight());
                fit.translate(-box.getCenterX(), -box.getCenterY());
                glyph = fit.createTransformedShape(glyph);
                box = glyph.getBounds2D();
            }
            int left = (int) Math.floor(box.getMinX());
            int w = Math.max((int) Math.ceil(box.getMaxX()) - left, 1);
            cells.add(new int[] {width, w, left, (int) Math.round(adv)});
            shapes.add(AffineTransform.getTranslateInstance(width - left, height - PAD).createTransformedShape(glyph));
            width += w + 2;
        }

        BufferedImage rgb = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
        Graphics2D g = smooth(rgb);
        g.setColor(Color.WHITE);
        shapes.forEach(g::fill);
        // Copy the coverage as is: Java's own conversion to grey would change the edge pixels.
        BufferedImage grey = new BufferedImage(width, height, BufferedImage.TYPE_BYTE_GRAY);
        for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
                grey.getRaster().setSample(x, y, 0, rgb.getRGB(x, y) & 0xFF);
            }
        }
        ImageIO.write(grey, "png", out.resolve(s.id + ".png").toFile());

        StringBuilder f = new StringBuilder();
        f.append("info face=\"" + s.id + "\" size=" + height + " bold=0 italic=0 charset=\"\" unicode=1 "
            + "stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2 outline=0\n");
        f.append("common lineHeight=" + height + " base=" + (height - PAD) + " scaleW=" + width
            + " scaleH=" + height + " pages=1 packed=0\n");
        f.append("page id=0 file=\"" + s.id + ".png\"\nchars count=" + cells.size() + "\n");
        for (int i = 0; i < cells.size(); i++) {
            int[] c = cells.get(i);
            f.append("char id=" + (int) s.chars.charAt(i) + " x=" + c[0] + " y=0 width=" + c[1] + " height=" + height
                + " xoffset=" + c[2] + " yoffset=0 xadvance=" + c[3] + " page=0 chnl=15\n");
        }
        Files.writeString(out.resolve(s.id + ".fnt"), f.toString());
    }

    // Drawn on a 320 pixel grid, whatever the size.
    static void icon(String folder, int px) throws Exception {
        BufferedImage img = new BufferedImage(px, px, BufferedImage.TYPE_INT_ARGB);
        Graphics2D g = smooth(img);
        g.scale(px / 320.0, px / 320.0);
        g.setColor(Color.BLACK);
        g.fill(new Ellipse2D.Double(4, 4, 312, 312));
        g.setStroke(new BasicStroke(30, BasicStroke.CAP_BUTT, BasicStroke.JOIN_MITER));
        int[] colors = {0xE0302A, 0xF08A10, 0x2FBF5B, 0x1E90FF, 0x8A4FD0};
        for (int i = 0; i < colors.length; i++) {
            g.setColor(new Color(colors[i]));
            g.draw(new Arc2D.Double(37, 37, 246, 246, -150 - 48 * i, -42, Arc2D.OPEN));
        }
        Shape text = load(NUMBERS).deriveFont(150f).createGlyphVector(FRC, "5K").getOutline();
        Rectangle2D box = text.getBounds2D();
        g.setColor(Color.WHITE);
        g.fill(AffineTransform.getTranslateInstance(160 - box.getCenterX(), 162 - box.getCenterY()).createTransformedShape(text));
        Files.createDirectories(Path.of(folder, "drawables"));
        ImageIO.write(img, "png", new File(folder, "drawables/launcher_icon.png"));
    }

    static Graphics2D smooth(BufferedImage img) {
        Graphics2D g = img.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setRenderingHint(RenderingHints.KEY_STROKE_CONTROL, RenderingHints.VALUE_STROKE_PURE);
        return g;
    }
}
