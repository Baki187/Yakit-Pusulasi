package com.yolhesaplayici.dto;

import jakarta.validation.Constraint;
import jakarta.validation.ConstraintValidator;
import jakarta.validation.ConstraintValidatorContext;
import jakarta.validation.Payload;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/** Noktanın etiketi dolu olmalıdır (hesaplamada isteğe bağlı, kayıtlı rotada zorunlu). Hata {@code label} alanına yazılır. */
@Documented
@Target({ElementType.FIELD, ElementType.TYPE_USE})
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = LabelRequired.Validator.class)
public @interface LabelRequired {

    String message() default "Etiket boş olamaz";

    Class<?>[] groups() default {};

    Class<? extends Payload>[] payload() default {};

    class Validator implements ConstraintValidator<LabelRequired, GeoPointDto> {

        @Override
        public boolean isValid(GeoPointDto point, ConstraintValidatorContext context) {
            if (point == null || (point.label() != null && !point.label().isBlank())) {
                return true; // noktanın zorunluluğu @NotNull ile denetlenir
            }
            context.disableDefaultConstraintViolation();
            context.buildConstraintViolationWithTemplate(context.getDefaultConstraintMessageTemplate())
                    .addPropertyNode("label")
                    .addConstraintViolation();
            return false;
        }
    }
}
