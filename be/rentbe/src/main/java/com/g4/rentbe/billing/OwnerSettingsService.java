package com.g4.rentbe.billing;

import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** H40 - moi chu nha co dung 1 dong cai dat, tao mac dinh neu chua co. */
@Service
@RequiredArgsConstructor
public class OwnerSettingsService {

    private final OwnerSettingsRepository ownerSettingsRepository;
    private final UserService userService;

    public OwnerSettings getOrCreate(Long ownerId) {
        return ownerSettingsRepository.findByOwnerId(ownerId).orElseGet(() -> {
            User owner = userService.getById(ownerId);
            return ownerSettingsRepository.save(OwnerSettings.builder().owner(owner).build());
        });
    }

    public OwnerSettings update(Long ownerId, OwnerSettingsRequest request) {
        OwnerSettings settings = getOrCreate(ownerId);
        settings.setElectricityPrice(request.electricityPrice());
        settings.setWaterPrice(request.waterPrice());
        settings.setBillingDay(request.billingDay());
        return ownerSettingsRepository.save(settings);
    }
}
