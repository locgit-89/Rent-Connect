package com.g4.rentbe.config;

import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;

/** Bat @Scheduled cho toan bo app - can cho ContractRenewalScheduler (yeu cau 7, 2026-07-12). */
@Configuration
@EnableScheduling
public class SchedulingConfig {
}
