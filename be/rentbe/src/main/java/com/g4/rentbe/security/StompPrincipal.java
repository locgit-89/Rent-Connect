package com.g4.rentbe.security;

import java.security.Principal;

/** Principal toi gian cho STOMP session: name = userId dang string, dung lam dich cho convertAndSendToUser. */
public record StompPrincipal(String name) implements Principal {

    @Override
    public String getName() {
        return name;
    }
}
