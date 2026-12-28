package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;

import java.util.List;

/** Rota hesaplayan dış sunucu */
interface RouteServer extends ExternalServerChain.Server {

    /** @throws com.yolhesaplayici.exception.RouteNotFoundException noktalar arasında rota yoksa */
    RoutingResult route(List<GeoPointDto> points);
}
