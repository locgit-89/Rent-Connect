package com.g4.rentbe.common;

import java.math.BigDecimal;

/** Vd 3.500.000 -> "3tr5" (xem H2: "3 trieu 500 nghin se hien thi la 3tr5"). */
public final class PriceFormatter {

    private PriceFormatter() {
    }

    public static String toShortLabel(BigDecimal price) {
        long value = price.longValue();
        long millions = value / 1_000_000;
        long remainder = value % 1_000_000;
        int hundredThousand = (int) (remainder / 100_000);

        if (millions == 0) {
            long thousands = value / 1_000;
            return thousands + "k";
        }
        return hundredThousand > 0 ? millions + "tr" + hundredThousand : millions + "tr";
    }
}
