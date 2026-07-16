package com.g4.rentbe.search;

import jakarta.validation.constraints.NotBlank;

/**
 * H10 - yeu cau tim kiem bang AI. lat/lng/radiusKm la vi tri va ban kinh dang
 * hien thi tren ban do (dung lam diem neo mac dinh neu cau tim kiem khong
 * nhac den dia diem cu the nao).
 */
public record AiSearchRequest(
        @NotBlank String query,
        Double lat,
        Double lng,
        Double radiusKm
) {
}
