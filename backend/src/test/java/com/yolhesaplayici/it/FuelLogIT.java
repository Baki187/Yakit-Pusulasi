package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class FuelLogIT extends AbstractIntegrationTest {

    private static final LocalDate TODAY = LocalDate.now(ZoneId.of("Europe/Istanbul"));

    @Test
    @DisplayName("L1: ekle, listele (sayfalı, araca ve tarihe göre), düzenle, sil")
    void l1Crud() throws Exception {
        TestUser user = register();
        long carA = addPetrolCar(user, Map.of());
        long carB = addPetrolCar(user, Map.of());
        Map<String, Object> body = log(carA, TODAY.minusDays(10), 10_000, 30);
        body.put("totalCostTl", 1000);
        long first = json(create(user, body).andExpect(status().isCreated())
                .andExpect(jsonPath("$.unit").value("L"))
                .andExpect(jsonPath("$.unitPriceTl").value(33.333))
                .andExpect(jsonPath("$.isFullTank").value(true))
                .andExpect(jsonPath("$.fueledAt").value(TODAY.minusDays(10).toString()))).get("id").asLong();
        long second = add(user, log(carA, TODAY, 10_500, 35));
        long other = add(user, log(carB, TODAY.minusDays(5), 500, 20));

        list(user, "").andExpect(jsonPath("$.totalElements").value(3))
                .andExpect(jsonPath("$.size").value(20))
                .andExpect(jsonPath("$.content[*].id", contains((int) second, (int) other, (int) first)));
        list(user, "?vehicleId=" + carA).andExpect(jsonPath("$.content[*].id", contains((int) second, (int) first)));
        list(user, "?size=1&page=1").andExpect(jsonPath("$.totalPages").value(3))
                .andExpect(jsonPath("$.content[*].id", contains((int) other)));
        list(user, "?from=" + TODAY.minusDays(10) + "&to=" + TODAY.minusDays(5))
                .andExpect(jsonPath("$.content[*].id", contains((int) other, (int) first)));
        for (String query : new String[]{"?size=101", "?size=0", "?page=-1", "?from=dun"}) {
            performAs(user, get("/api/me/fuel-logs" + query)).andExpect(status().isBadRequest());
        }

        body.put("liters", 25);
        body.put("isFullTank", false);
        performAs(user, withJson(put("/api/me/fuel-logs/" + first), body)).andExpect(status().isOk())
                .andExpect(jsonPath("$.liters").value(25.0))
                .andExpect(jsonPath("$.unitPriceTl").value(40.0))
                .andExpect(jsonPath("$.isFullTank").value(false));
        performAs(user, delete("/api/me/fuel-logs/" + first)).andExpect(status().isNoContent());
        performAs(user, delete("/api/me/fuel-logs/" + first)).andExpect(status().isNotFound());
        assertEquals(2, countRows("fuel_logs", "user_id", user.id()));
    }

    @Test
    @DisplayName("L2: ileri tarih, izinsiz yakıt türü ve sınır dışı değerler 400")
    void l2InvalidFields() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of());

        expectInvalid(user, car, "fueledAt", TODAY.plusDays(1).toString());
        expectInvalid(user, car, "fueledAt", "1999-12-31");
        expectInvalid(user, car, "fuelType", "diesel");
        expectInvalid(user, car, "fuelType", "su");
        expectInvalid(user, car, "liters", 0);
        expectInvalid(user, car, "liters", 0.004); // 0,00'a yuvarlanır
        expectInvalid(user, car, "liters", 200.01);
        expectInvalid(user, car, "totalCostTl", -1);
        expectInvalid(user, car, "totalCostTl", 100000.01);
        expectInvalid(user, car, "odometerKm", -1);
        expectInvalid(user, car, "odometerKm", 2_000_001);
        expectInvalid(user, car, "odometerKm", null);
        assertEquals(0, countRows("fuel_logs", "user_id", user.id()));

        Map<String, Object> limits = log(car, LocalDate.of(2000, 1, 1), 0, 200);
        limits.put("totalCostTl", 0);
        limits.put("fuelType", "lpg"); // benzinli araca izinli
        create(user, limits).andExpect(status().isCreated());
    }

    @Test
    @DisplayName("L2: km önceki kayıttan küçük veya sonrakinden büyük olamaz; aynı tarihte oluşturulma sırası geçerli")
    void l2OdometerMustBeConsistent() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of());
        long first = add(user, log(car, TODAY.minusDays(20), 10_000, 30));
        long second = add(user, log(car, TODAY.minusDays(10), 10_500, 30));

        expectOdometerError(create(user, log(car, TODAY, 10_499, 30)));                // sonraki, geri gitmiş
        expectOdometerError(create(user, log(car, TODAY.minusDays(15), 10_501, 30)));  // araya, fazla
        expectOdometerError(create(user, log(car, TODAY.minusDays(15), 9_999, 30)));   // araya, az
        expectOdometerError(create(user, log(car, TODAY.minusDays(30), 10_001, 30)));  // en başa, fazla
        expectOdometerError(create(user, log(car, TODAY.minusDays(10), 10_400, 30)));  // aynı gün: sonradan eklenen
        long sameDay = add(user, log(car, TODAY.minusDays(10), 10_500, 30));           // eşit olabilir
        add(user, log(car, TODAY.minusDays(15), 10_250, 30));

        // Güncellemede kaydın kendi eski değeri hesaba katılmaz
        update(user, first, log(car, TODAY.minusDays(20), 10_200, 30)).andExpect(status().isOk());
        expectOdometerError(update(user, first, log(car, TODAY.minusDays(20), 10_251, 30)));
        expectOdometerError(update(user, second, log(car, TODAY.minusDays(10), 10_501, 30))); // aynı günkü sonraki
        update(user, sameDay, log(car, TODAY, 11_000, 30)).andExpect(status().isOk());
        update(user, second, log(car, TODAY.minusDays(10), 10_900, 30)).andExpect(status().isOk());

        // Diğer aracın kayıtları etkilemez
        create(user, log(addPetrolCar(user, Map.of()), TODAY, 5, 30)).andExpect(status().isCreated());
    }

    @Test
    @DisplayName("L3 / T13: başkasının aracı ve kaydı 404; misafir 401")
    void l3OthersDataIsNotFound() throws Exception {
        TestUser owner = register();
        TestUser other = register();
        long car = addPetrolCar(owner, Map.of());
        long id = add(owner, log(car, TODAY, 10_000, 30));
        long otherCar = addPetrolCar(other, Map.of());

        create(other, log(car, TODAY, 10_100, 30)).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        update(other, id, log(otherCar, TODAY, 1, 1)).andExpect(status().isNotFound());
        performAs(other, delete("/api/me/fuel-logs/" + id)).andExpect(status().isNotFound());
        performAs(other, get("/api/me/fuel-logs?vehicleId=" + car)).andExpect(status().isNotFound());
        stats(other, car, "").andExpect(status().isNotFound());
        apply(other, car).andExpect(status().isNotFound());
        update(owner, id, log(otherCar, TODAY, 1, 1)).andExpect(status().isNotFound()); // kayıt başkasının aracına taşınamaz
        list(other, "").andExpect(jsonPath("$.totalElements").value(0));
        mockMvc.perform(get("/api/me/fuel-logs")).andExpect(status().isUnauthorized());
        assertEquals(1, countRows("fuel_logs", "user_vehicle_id", car));
    }

    @Test
    @DisplayName("L4: 600 km'de 42 L → 7,00; fark %5'ten büyükse öneri")
    void l4RealConsumption() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of()); // fabrika 6,80 / 4,90 → birleşik 5,85
        addFullTanks(user, car);

        stats(user, car, "").andExpect(status().isOk())
                .andExpect(jsonPath("$.userVehicleId").value(car))
                .andExpect(jsonPath("$.activeFuelType").value("petrol"))
                .andExpect(jsonPath("$.unit").value("L"))
                .andExpect(jsonPath("$.realConsumption").value(7.0))
                .andExpect(jsonPath("$.intervalCount").value(1))
                .andExpect(jsonPath("$.intervalDistanceKm").value(600))
                .andExpect(jsonPath("$.effectiveCombinedConsumption").value(5.85))
                .andExpect(jsonPath("$.differencePercent").value(19.66))
                .andExpect(jsonPath("$.suggestApply").value(true));

        long close = addPetrolCar(user, Map.of("customConsumptionCityL100km", 7.5, "customConsumptionHighwayL100km", 6.4));
        addFullTanks(user, close);
        stats(user, close, "").andExpect(jsonPath("$.effectiveCombinedConsumption").value(6.95))
                .andExpect(jsonPath("$.suggestApply").value(false));
    }

    @Test
    @DisplayName("L5: uygulama yüzde düzeltmeyi yazar, doğrudan değerleri temizler, diğer alanları korur")
    void l5ApplyRealConsumption() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of("nickname", "Clio", "customFuelPrice", 50,
                "customConsumptionCityL100km", 10, "customConsumptionHighwayL100km", 9));
        addFullTanks(user, car);

        apply(user, car).andExpect(status().isOk())
                .andExpect(jsonPath("$.appliedAdjustmentPercent").value(19.66))
                .andExpect(jsonPath("$.vehicle.consumptionAdjustmentPercent").value(19.66))
                .andExpect(jsonPath("$.vehicle.customConsumptionCityL100km", nullValue()))
                .andExpect(jsonPath("$.vehicle.customConsumptionHighwayL100km", nullValue()))
                .andExpect(jsonPath("$.vehicle.effectiveConsumptionCityL100km").value(8.14))    // 6,80 × 1,1966
                .andExpect(jsonPath("$.vehicle.effectiveConsumptionHighwayL100km").value(5.86)); // 4,90 × 1,1966
        performAs(user, get("/api/me/vehicles")).andExpect(status().isOk())
                .andExpect(jsonPath("$[0].nickname").value("Clio"))
                .andExpect(jsonPath("$[0].customFuelPrice").value(50.0))
                .andExpect(jsonPath("$[0].consumptionAdjustmentPercent").value(19.66))
                .andExpect(jsonPath("$[0].customConsumptionCityL100km", nullValue()));
        stats(user, car, "").andExpect(jsonPath("$.effectiveCombinedConsumption").value(7.0))
                .andExpect(jsonPath("$.suggestApply").value(false));
    }

    @Test
    @DisplayName("L5: LPG'de katsayı hesaba katılır; fabrika değerinden çok uzak tüketim 400")
    void l5LpgAndOutOfRange() throws Exception {
        TestUser user = register();
        long lpgCar = addPetrolCar(user, Map.of("activeFuelType", "lpg"));
        for (int km : new int[]{10_000, 10_600}) {
            Map<String, Object> body = log(lpgCar, TODAY, km, 42);
            body.put("fuelType", "lpg");
            add(user, body);
        }
        // 7,00 / (5,85 × 1,20) − 1
        apply(user, lpgCar).andExpect(status().isOk())
                .andExpect(jsonPath("$.appliedAdjustmentPercent").value(-0.28));

        long car = addPetrolCar(user, Map.of());
        add(user, log(car, TODAY, 10_000, 30));
        add(user, log(car, TODAY, 10_600, 100)); // 16,67 L/100 km
        apply(user, car).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    @DisplayName("L6: veri yetersizken uygulama 409; istatistikte gerçek tüketim null")
    void l6Unavailable() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of());
        add(user, log(car, TODAY, 10_000, 30));

        apply(user, car).andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("REAL_CONSUMPTION_UNAVAILABLE"));
        stats(user, car, "").andExpect(status().isOk())
                .andExpect(jsonPath("$.realConsumption", nullValue()))
                .andExpect(jsonPath("$.differencePercent", nullValue()))
                .andExpect(jsonPath("$.suggestApply").value(false));
    }

    @Test
    @DisplayName("L6: PHEV elektrik modunda gerçek tüketim hesaplanmaz, benzin tüketimi bozulmaz")
    void l6PhevElectricIsNotApplied() throws Exception {
        TestUser user = register();
        long car = json(performAs(user, withJson(post("/api/me/vehicles"),
                Map.of("trimId", anyTrimId("phev"), "activeFuelType", "electric")))
                .andExpect(status().isCreated())).get("id").asLong();
        for (int km : new int[]{10_000, 10_600}) {
            Map<String, Object> body = log(car, TODAY, km, 15);
            body.put("fuelType", "electric");
            create(user, body).andExpect(status().isCreated()).andExpect(jsonPath("$.unit").value("kWh"));
        }

        stats(user, car, "").andExpect(jsonPath("$.unit").value("kWh"))
                .andExpect(jsonPath("$.realConsumption", nullValue()));
        apply(user, car).andExpect(status().isConflict());
    }

    @Test
    @DisplayName("L7: aylık özet; kaydı olmayan ay 0, eski ay dışarıda, ay sayısı 1-24")
    void l7MonthlySummary() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of());
        YearMonth current = YearMonth.from(TODAY);
        add(user, log(car, current.minusMonths(3).atDay(1), 9_000, 10));
        add(user, log(car, current.minusMonths(2).atDay(1), 10_000, 30));
        Map<String, Object> lpg = log(car, current.minusMonths(2).atEndOfMonth(), 10_400, 20);
        lpg.put("fuelType", "lpg");
        add(user, lpg);

        stats(user, car, "?months=3").andExpect(status().isOk())
                .andExpect(jsonPath("$.monthly[*].month", contains(current.minusMonths(2).toString(),
                        current.minusMonths(1).toString(), current.toString())))
                .andExpect(jsonPath("$.monthly[0].totalCostTl").value(2000.0)) // iki türün toplamı
                .andExpect(jsonPath("$.monthly[0].totalAmount").value(30.0))   // yalnızca aktif yakıt
                .andExpect(jsonPath("$.monthly[0].logCount").value(2))
                .andExpect(jsonPath("$.monthly[1].totalCostTl").value(0.0))
                .andExpect(jsonPath("$.monthly[1].totalAmount").value(0.0))
                .andExpect(jsonPath("$.monthly[1].logCount").value(0));
        stats(user, car, "").andExpect(jsonPath("$.monthly.length()").value(6));
        stats(user, car, "?months=24").andExpect(jsonPath("$.monthly.length()").value(24));
        stats(user, car, "?months=0").andExpect(status().isBadRequest());
        stats(user, car, "?months=25").andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("L8: araç silinince kayıtları kalmaz")
    void l8VehicleDeletion() throws Exception {
        TestUser user = register();
        long car = addPetrolCar(user, Map.of());
        long otherCar = addPetrolCar(user, Map.of());
        addFullTanks(user, car);
        add(user, log(otherCar, TODAY, 10, 30));

        performAs(user, delete("/api/me/vehicles/" + car)).andExpect(status().isNoContent());

        assertEquals(0, countRows("fuel_logs", "user_vehicle_id", car));
        assertEquals(1, countRows("fuel_logs", "user_id", user.id()));
    }

    /** Clio 1.0 TCe Joy: fabrika 6,80 / 4,90 */
    private long addPetrolCar(TestUser user, Map<String, Object> extra) throws Exception {
        Map<String, Object> vehicle = new HashMap<>(Map.of("activeFuelType", "petrol", "trimId",
                jdbcTemplate.queryForObject("SELECT id FROM trims WHERE trim_name = 'Clio 1.0 TCe Joy'", Long.class)));
        vehicle.putAll(extra);
        return json(performAs(user, withJson(post("/api/me/vehicles"), vehicle))
                .andExpect(status().isCreated())).get("id").asLong();
    }

    /** 600 km arayla iki dolu depo; ikincisi 42 L */
    private void addFullTanks(TestUser user, long vehicleId) throws Exception {
        add(user, log(vehicleId, TODAY.minusDays(7), 10_000, 35));
        add(user, log(vehicleId, TODAY, 10_600, 42));
    }

    private static Map<String, Object> log(long vehicleId, LocalDate date, int odometerKm, int liters) {
        return new HashMap<>(Map.of("userVehicleId", vehicleId, "fueledAt", date.toString(), "fuelType", "petrol",
                "liters", liters, "totalCostTl", 1000, "odometerKm", odometerKm, "isFullTank", true));
    }

    private ResultActions create(TestUser user, Object body) throws Exception {
        return performAs(user, withJson(post("/api/me/fuel-logs"), body));
    }

    private long add(TestUser user, Object body) throws Exception {
        return json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
    }

    private ResultActions update(TestUser user, long id, Object body) throws Exception {
        return performAs(user, withJson(put("/api/me/fuel-logs/" + id), body));
    }

    private ResultActions list(TestUser user, String query) throws Exception {
        return performAs(user, get("/api/me/fuel-logs" + query)).andExpect(status().isOk());
    }

    private ResultActions stats(TestUser user, long vehicleId, String query) throws Exception {
        return performAs(user, get("/api/me/vehicles/" + vehicleId + "/fuel-stats" + query));
    }

    private ResultActions apply(TestUser user, long vehicleId) throws Exception {
        return performAs(user, post("/api/me/vehicles/" + vehicleId + "/apply-real-consumption"));
    }

    private void expectInvalid(TestUser user, long vehicleId, String field, Object value) throws Exception {
        Map<String, Object> body = log(vehicleId, TODAY, 10_000, 30);
        body.put(field, value);
        create(user, body).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.fields", contains(field)));
    }

    private static void expectOdometerError(ResultActions result) throws Exception {
        result.andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.fields", contains("odometerKm")));
    }
}
