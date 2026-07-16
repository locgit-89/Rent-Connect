package com.g4.rentbe.verification;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface MockBankAccountRepository extends JpaRepository<MockBankAccount, Long> {
    Optional<MockBankAccount> findByAccountNumber(String accountNumber);
}
