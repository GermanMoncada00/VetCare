package com.vetcare.model;

import java.math.BigDecimal;

public class ChartPoint {

    private final String etiqueta;
    private final BigDecimal valor;
    private final int cantidad;

    public ChartPoint(String etiqueta, BigDecimal valor, int cantidad) {
        this.etiqueta = etiqueta;
        this.valor = valor != null ? valor : BigDecimal.ZERO;
        this.cantidad = cantidad;
    }

    public String getEtiqueta() {
        return etiqueta;
    }

    public BigDecimal getValor() {
        return valor;
    }

    public int getCantidad() {
        return cantidad;
    }
}
