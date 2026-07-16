package com.g4.rentbe.room;

import com.g4.rentbe.address.Address;
import com.g4.rentbe.common.enums.RoomStatus;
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
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "rooms")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Room {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    @Column(nullable = false, length = 150)
    private String title;

    @Column(columnDefinition = "text")
    private String description;

    private Double area;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "address_id", nullable = false)
    private Address address;

    @Column(nullable = false, precision = 14, scale = 0)
    private BigDecimal price;

    @Column(name = "has_wifi", nullable = false)
    @Builder.Default
    private boolean hasWifi = false;

    @Column(name = "has_kitchen", nullable = false)
    @Builder.Default
    private boolean hasKitchen = false;

    @Column(name = "has_balcony", nullable = false)
    @Builder.Default
    private boolean hasBalcony = false;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.NAMED_ENUM)
    @Column(nullable = false, length = 30)
    @Builder.Default
    private RoomStatus status = RoomStatus.AVAILABLE;

    @OneToMany(mappedBy = "room", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("sortOrder ASC")
    @Builder.Default
    private List<RoomImage> images = new ArrayList<>();

    // yeu cau 2/3/6 (2026-07-15) - xem giai thich tung cot trong db/dulieu.sql
    @Column(name = "review_message", columnDefinition = "text")
    private String reviewMessage;

    @Column(name = "review_message_read", nullable = false)
    @Builder.Default
    private boolean reviewMessageRead = true;

    @Column(name = "hidden_snapshot_description", columnDefinition = "text")
    private String hiddenSnapshotDescription;

    @Column(name = "hidden_snapshot_images", columnDefinition = "text")
    private String hiddenSnapshotImages;

    @Column(name = "photos_edited", nullable = false)
    @Builder.Default
    private boolean photosEdited = false;

    @Column(name = "description_edited", nullable = false)
    @Builder.Default
    private boolean descriptionEdited = false;

    @Column(name = "pending_disable", nullable = false)
    @Builder.Default
    private boolean pendingDisable = false;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;
}
