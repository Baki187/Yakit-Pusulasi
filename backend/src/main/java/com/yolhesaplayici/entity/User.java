package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.BatchSize;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

@Entity
@Table(name = "users")
@Getter @Setter @NoArgsConstructor
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Küçük harfe çevrilerek saklanır. */
    @Column(nullable = false, length = 254)
    private String email;

    /** BCrypt özeti. */
    @Column(name = "password_hash", nullable = false, length = 100)
    private String passwordHash;

    @Column(name = "display_name", nullable = false, length = 80)
    private String displayName;

    /** 'active' | 'blocked' */
    @Column(nullable = false, length = 20)
    private String status = "active";

    /** 'tr' | 'en' */
    @Column(name = "preferred_language", nullable = false, length = 5)
    private String preferredLanguage = "tr";

    /** '1m' | '3m' | '12m' | 'unlimited' */
    @Column(name = "route_retention", nullable = false, length = 10)
    private String routeRetention = "unlimited";

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();

    @Column(name = "updated_at")
    private LocalDateTime updatedAt = LocalDateTime.now();

    @Column(name = "last_login_at")
    private LocalDateTime lastLoginAt;

    /** EAGER: güvenlik filtresi rolü, açık bir oturum olmadan okur. */
    @ManyToMany(fetch = FetchType.EAGER)
    @BatchSize(size = 100) // kullanıcı listesinde roller satır satır değil, topluca okunur
    @JoinTable(name = "user_roles",
            joinColumns = @JoinColumn(name = "user_id"),
            inverseJoinColumns = @JoinColumn(name = "role_id"))
    private Set<Role> roles = new HashSet<>();

    public boolean isBlocked() {
        return "blocked".equals(status);
    }
}
