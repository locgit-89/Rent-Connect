package com.g4.rentbe.common;

import java.text.Normalizer;
import java.util.regex.Pattern;

/** So sanh 2 chuoi tieng Viet "long-khoan" (bo dau, thuong hoa, gop khoang trang) - dung khi doi chieu OCR/nhap tay. */
public final class TextNormalizer {

    private static final Pattern DIACRITICS = Pattern.compile("\\p{InCombiningDiacriticalMarks}+");
    private static final Pattern EXTRA_SPACE = Pattern.compile("\\s+");

    private TextNormalizer() {
    }

    public static String normalize(String s) {
        if (s == null) return "";
        String noDiacritics = DIACRITICS.matcher(Normalizer.normalize(s, Normalizer.Form.NFD)).replaceAll("");
        noDiacritics = noDiacritics.replace('đ', 'd').replace('Đ', 'D');
        return EXTRA_SPACE.matcher(noDiacritics.trim().toLowerCase()).replaceAll(" ");
    }

    public static boolean looseEquals(String a, String b) {
        return normalize(a).equals(normalize(b));
    }
}
