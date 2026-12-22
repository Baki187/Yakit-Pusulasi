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

/**
 * Araç girdisi tam olarak bir biçimde olmalıdır: yalnızca {@code userVehicleId}, ya da
 * {@code trimId} + {@code activeFuelType} (+ isteğe bağlı {@code customFuelPrice}).
 */
@Documented
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = ValidVehicleInput.Validator.class)
public @interface ValidVehicleInput {

    String message() default "Kayıtlı araç ya da donanım ve yakıt türü (yalnızca biri) gönderilmelidir";

    Class<?>[] groups() default {};

    Class<? extends Payload>[] payload() default {};

    class Validator implements ConstraintValidator<ValidVehicleInput, VehicleInputDto> {

        @Override
        public boolean isValid(VehicleInputDto input, ConstraintValidatorContext context) {
            if (input == null) {
                return true; // zorunluluk @NotNull ile denetlenir
            }
            if (input.userVehicleId() != null) {
                return input.trimId() == null && input.activeFuelType() == null && input.customFuelPrice() == null;
            }
            return input.trimId() != null && input.activeFuelType() != null;
        }
    }
}
