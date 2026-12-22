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
import java.util.HashSet;
import java.util.Objects;
import java.util.Set;

/** Her yakıt türü güncelleme isteğinde en çok bir kez bulunabilir. */
@Documented
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = DistinctFuelTypes.Validator.class)
public @interface DistinctFuelTypes {

    String message() default "Her yakıt türü en çok bir kez gönderilebilir";

    Class<?>[] groups() default {};

    Class<? extends Payload>[] payload() default {};

    class Validator implements ConstraintValidator<DistinctFuelTypes, FuelPriceUpdateRequestDto> {

        @Override
        public boolean isValid(FuelPriceUpdateRequestDto request, ConstraintValidatorContext context) {
            if (request == null || request.items() == null) {
                return true; // zorunluluk @NotNull ile denetlenir
            }
            Set<String> seen = new HashSet<>();
            boolean distinct = request.items().stream()
                    .filter(Objects::nonNull)
                    .map(FuelPriceUpdateItemDto::fuelType)
                    .filter(Objects::nonNull)
                    .allMatch(seen::add);
            if (!distinct) {
                // Hata yanıtının fields listesinde görünsün diye alana bağlanır
                context.disableDefaultConstraintViolation();
                context.buildConstraintViolationWithTemplate(context.getDefaultConstraintMessageTemplate())
                        .addPropertyNode("items")
                        .addConstraintViolation();
            }
            return distinct;
        }
    }
}
