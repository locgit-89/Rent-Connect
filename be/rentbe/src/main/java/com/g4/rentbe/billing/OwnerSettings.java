package com.g4.rentbe.billing;

import com.g4.rentbe.user.User;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.math.BigDecimal;
import java.time.Instant;

/** H40 - thong tin ky thuat cua chu nha: gia dien/nuoc, ngay tinh tien. */
@Entity
@Table(name = "owner_settings")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OwnerSettings {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id", nullable = false, unique = true)
    private User owner;

    @Column(name = "electricity_price", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal electricityPrice = BigDecimal.ZERO;

    @Column(name = "water_price", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal waterPrice = BigDecimal.ZERO;

    @Column(name = "billing_day", nullable = false)
    @Builder.Default
    private short billingDay = 1;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;
}
