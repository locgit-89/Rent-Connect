package com.g4.rentbe.billing;

import com.g4.rentbe.contract.Contract;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.Instant;

/** H37/H42 - hoa don dien nuoc hang thang tinh cho mot hop dong dang hieu luc. */
@Entity
@Table(name = "utility_bills", uniqueConstraints = @UniqueConstraint(columnNames = {"contract_id", "month", "year"}))
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class UtilityBill {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "contract_id", nullable = false)
    private Contract contract;

    @Column(nullable = false)
    private short month;

    @Column(nullable = false)
    private short year;

    // Loi 1 (2026-07-16) - chi so dien/nuoc phai la so nguyen, scale=0.
    @Column(name = "electricity_old", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal electricityOld = BigDecimal.ZERO;

    @Column(name = "electricity_new", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal electricityNew = BigDecimal.ZERO;

    @Column(name = "water_old", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal waterOld = BigDecimal.ZERO;

    @Column(name = "water_new", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal waterNew = BigDecimal.ZERO;

    @Column(name = "rent_price", nullable = false, precision = 14, scale = 0)
    private BigDecimal rentPrice;

    @Column(name = "electricity_price", nullable = false, precision = 14, scale = 0)
    private BigDecimal electricityPrice;

    @Column(name = "water_price", nullable = false, precision = 14, scale = 0)
    private BigDecimal waterPrice;

    @Column(name = "total_amount", precision = 14, scale = 0)
    private BigDecimal totalAmount;

    @Column(name = "sent_at")
    private Instant sentAt;

    /** yeu cau 7 (2026-07-15) - anh hoa don dien/nuoc chu nha gui kem de khach doi chieu. */
    @Column(name = "receipt_image_url", columnDefinition = "text")
    private String receiptImageUrl;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;
}
