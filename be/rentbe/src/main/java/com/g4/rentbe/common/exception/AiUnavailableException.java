package com.g4.rentbe.common.exception;

/**
 * Nem ra khi goi Claude API that bai (thieu/sai API key, loi mang, rate
 * limit...) o bat ky tinh nang nao dung AI (eKYC mock - yeu cau 1, kiem
 * duyet anh phong - yeu cau 2). Dung chung voi AiSearchUnavailableException
 * (search/) - tach rieng vi cac Service goi no khong thuoc package search.
 */
public class AiUnavailableException extends RuntimeException {
    public AiUnavailableException(Throwable cause) {
        super(cause);
    }
}
