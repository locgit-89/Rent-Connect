package com.g4.rentbe.search;

/**
 * Loi 1 (2026-07-13) - nem ra khi goi Claude API that bai (thieu/sai API key,
 * loi mang, rate limit...) de AiSearchService biet ro rang AI khong chay
 * duoc, thay vi am tham fallback ve tim phong bat ky bo qua tieu chi (khong
 * con dung AI nua trong truong hop do - dung yeu cau "chi dung AI de tim
 * kiem, khong tich hop tim kiem thong thuong").
 */
public class AiSearchUnavailableException extends RuntimeException {
    public AiSearchUnavailableException(Throwable cause) {
        super(cause);
    }
}
