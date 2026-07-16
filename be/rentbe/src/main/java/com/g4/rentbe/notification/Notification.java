package com.g4.rentbe.notification;

import com.g4.rentbe.common.enums.NotificationType;
import com.g4.rentbe.contract.Contract;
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

import java.time.Instant;

/** Mau thong bao trong H27A duoc suy ra tu type: CONTRACT_NEW=xanh, CONTRACT_AMEND=vang, CONTRACT_END=do. */
@Entity
@Table(name = "notifications")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Notification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "room_id")
    private Room room;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "contract_id")
    private Contract contract;

    /**
     * Id cua ContractTemp tai thoi diem tao thong bao nay - KHONG map FK vi dong
     * tam se bi xoa sau khi khach xac nhan/huy. Con ton tai (con truy duoc bang
     * ContractTempRepository.findById) = con cho xu ly (H27A co nut Xac nhan/Huy);
     * khong con = da resolve (H27B chi doc).
     */
    @Column(name = "related_temp_id")
    private Long relatedTempId;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.NAMED_ENUM)
    @Column(nullable = false, length = 30)
    private NotificationType type;

    @Column(nullable = false, length = 150)
    private String title;

    @Column(columnDefinition = "text")
    private String content;

    @Column(name = "is_read", nullable = false)
    @Builder.Default
    private boolean read = false;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;
}
