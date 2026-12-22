package com.yolhesaplayici.security;

import com.yolhesaplayici.controller.AuthController;
import com.yolhesaplayici.controller.HealthController;
import com.yolhesaplayici.controller.MaintenanceController;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.config.BeanDefinition;
import org.springframework.context.annotation.ClassPathScanningCandidateComponentProvider;
import org.springframework.core.annotation.AnnotatedElementUtils;
import org.springframework.core.type.filter.AnnotationTypeFilter;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Yetkisiz uç eklenmesini yakalar: her controller metodu {@code @PreAuthorize} taşımalıdır. */
class PreAuthorizeCoverageTest {

    /** Kullanıcı yetkisi aranmayanlar; bakım ucunu MaintenanceTokenFilter korur. */
    private static final Set<String> PUBLIC_CONTROLLERS = Set.of(AuthController.class.getName(),
            HealthController.class.getName(), MaintenanceController.class.getName());

    @Test
    void everyEndpointRequiresAuthority() throws ClassNotFoundException {
        ClassPathScanningCandidateComponentProvider scanner = new ClassPathScanningCandidateComponentProvider(false);
        scanner.addIncludeFilter(new AnnotationTypeFilter(RestController.class));

        int checked = 0;
        List<String> unprotected = new ArrayList<>();
        for (BeanDefinition definition : scanner.findCandidateComponents("com.yolhesaplayici.controller")) {
            if (PUBLIC_CONTROLLERS.contains(definition.getBeanClassName())) {
                continue;
            }
            Class<?> controller = Class.forName(definition.getBeanClassName());
            for (Method method : controller.getDeclaredMethods()) {
                if (!AnnotatedElementUtils.hasAnnotation(method, RequestMapping.class)) {
                    continue;
                }
                checked++;
                if (!method.isAnnotationPresent(PreAuthorize.class)) {
                    unprotected.add(controller.getSimpleName() + "." + method.getName());
                }
            }
        }

        assertTrue(checked > 0, "Taramada hiç uç nokta bulunamadı");
        assertEquals(List.of(), unprotected, "@PreAuthorize taşımayan uç noktalar");
    }
}
