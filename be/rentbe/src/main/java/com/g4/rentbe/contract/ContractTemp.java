package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractActionType;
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
import org.hibernate.type.SqlTypes;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

/**
 * "Table A" trong dac ta (H33/H43): noi luu tam du lieu hop dong cho den khi
 * khach thue xac nhan o H27A/H27B, luc do moi copy sang {@link Contract} va
 * xoa dong nay.
 */
@Entity
@Table(name = "contracts_temp")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ContractTemp {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "room_id", nullable = false)
    private Room room;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "tenant_id")
    private User tenant;

    @Column(name = "tenant_name", nullable = false, length = 100)
    private String tenantName;

    @Column(name = "tenant_phone", nullable = false, length = 20)
    private String tenantPhone;

    @Column(nullable = false, precision = 14, scale = 0)
    private BigDecimal price;

    @Column(precision = 14, scale = 0)
    private BigDecimal deposit;

    @Column(columnDefinition = "text")
    private String note;

    @Column(name = "electricity_price", precision = 14, scale = 0)
    private BigDecimal electricityPrice;

    @Column(name = "water_price", precision = 14, scale = 0)
    private BigDecimal waterPrice;

    /** yeu cau 8 (2026-07-15) - xem giai thich trong Contract.java. Loi 1 (2026-07-16) - scale=0, phai la so nguyen. */
    @Column(name = "last_electricity_reading", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal lastElectricityReading = BigDecimal.ZERO;

    @Column(name = "last_water_reading", nullable = false, precision = 14, scale = 0)
    @Builder.Default
    private BigDecimal lastWaterReading = BigDecimal.ZERO;

    @Column(name = "move_in_date", nullable = false)
    private LocalDate moveInDate;

    @Column(name = "duration_months")
    private Short durationMonths;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.NAMED_ENUM)
    @Column(name = "action_type", nullable = false, length = 20)
    private ContractActionType actionType;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "target_contract_id")
    private Contract targetContract;

    /** Yeu cau 11 - true trong luc chu nha dang "Sua lai hop dong" (H33 mo lai). */
    @Column(nullable = false)
    @Builder.Default
    private boolean updating = false;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;
}
