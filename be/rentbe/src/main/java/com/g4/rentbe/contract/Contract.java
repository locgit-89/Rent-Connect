package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.user.User;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.annotations.UpdateTimestamp;
import org.hibernate.type.SqlTypes;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

@Entity
@Table(name = "contracts")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Contract {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "room_id", nullable = false)
    private Room room;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "tenant_id", nullable = false)
    private User tenant;

    @Column(nullable = false, precision = 14, scale = 0)
    private BigDecimal price;

    @Column(precision = 14, scale = 0)
    private BigDecimal deposit;

    @Column(columnDefinition = "text")
    private String note;

    /** Yeu cau 7 (2026-07-12) - don gia rieng cho hop dong nay, null = dung gia mac dinh o OwnerSettings (H40). */
    @Column(name = "electricity_price", precision = 14, scale = 0)
    private BigDecimal electricityPrice;

    @Column(name = "water_price", precision = 14, scale = 0)
    private BigDecimal waterPrice;

    /** yeu cau 8 (2026-07-15) - so dien/nuoc hien tai, dung lam "so cu" khi gui thong bao tien nha (yeu cau 7). */
    // Loi 1 (2026-07-16) - chi so dien/nuoc phai la so nguyen, scale=0.
    @Column(name = "last_electricity_reading", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal lastElectricityReading = BigDecimal.ZERO;

    @Column(name = "last_water_reading", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal lastWaterReading = BigDecimal.ZERO;

    @Column(name = "move_in_date", nullable = false)
    private LocalDate moveInDate;

    /** null = thue vo thoi han, khong tu dong gia han (xem ContractRenewalScheduler). */
    @Column(name = "duration_months")
    private Short durationMonths;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.NAMED_ENUM)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private ContractStatus status = ContractStatus.ACTIVE;

    @Column(name = "started_at", nullable = false)
    private Instant startedAt;

    @Column(name = "ended_at")
    private Instant endedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;
}
