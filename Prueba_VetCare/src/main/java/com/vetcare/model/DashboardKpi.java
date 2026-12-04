package com.vetcare.model;

import java.math.BigDecimal;

public class DashboardKpi {
    private BigDecimal ingresosTotales = BigDecimal.ZERO;
    private BigDecimal ingresosMesActual = BigDecimal.ZERO;
    private int facturasEmitidas;
    private int citasTotales;
    private int citasHoy;
    private int citasPendientes;
    private int pacientesActivos;
    private int clientesActivos;
    private int productosActivos;
    private int productosStockBajo;

    public BigDecimal getIngresosTotales() { return ingresosTotales; }
    public void setIngresosTotales(BigDecimal ingresosTotales) { this.ingresosTotales = ingresosTotales != null ? ingresosTotales : BigDecimal.ZERO; }
    public BigDecimal getIngresosMesActual() { return ingresosMesActual; }
    public void setIngresosMesActual(BigDecimal ingresosMesActual) { this.ingresosMesActual = ingresosMesActual != null ? ingresosMesActual : BigDecimal.ZERO; }
    public int getFacturasEmitidas() { return facturasEmitidas; }
    public void setFacturasEmitidas(int facturasEmitidas) { this.facturasEmitidas = facturasEmitidas; }
    public int getCitasTotales() { return citasTotales; }
    public void setCitasTotales(int citasTotales) { this.citasTotales = citasTotales; }
    public int getCitasHoy() { return citasHoy; }
    public void setCitasHoy(int citasHoy) { this.citasHoy = citasHoy; }
    public int getCitasPendientes() { return citasPendientes; }
    public void setCitasPendientes(int citasPendientes) { this.citasPendientes = citasPendientes; }
    public int getPacientesActivos() { return pacientesActivos; }
    public void setPacientesActivos(int pacientesActivos) { this.pacientesActivos = pacientesActivos; }
    public int getClientesActivos() { return clientesActivos; }
    public void setClientesActivos(int clientesActivos) { this.clientesActivos = clientesActivos; }
    public int getProductosActivos() { return productosActivos; }
    public void setProductosActivos(int productosActivos) { this.productosActivos = productosActivos; }
    public int getProductosStockBajo() { return productosStockBajo; }
    public void setProductosStockBajo(int productosStockBajo) { this.productosStockBajo = productosStockBajo; }
}
