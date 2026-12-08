package com.vetcare.model;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public class CierreCaja {
    private int idCierre;
    private LocalDateTime fechaApertura;
    private LocalDateTime fechaCierre;
    private long idUsuario;
    private String nombreUsuario;
    private String nombreResponsable;
    private BigDecimal saldoInicial = BigDecimal.ZERO;
    private int totalFacturas;
    private int facturasPagadas;
    private int facturasPendientes;
    private int facturasAnuladas;
    private BigDecimal totalIngresos = BigDecimal.ZERO;
    private BigDecimal ingresosEfectivo = BigDecimal.ZERO;
    private BigDecimal ingresosTarjeta = BigDecimal.ZERO;
    private BigDecimal ingresosTransferencia = BigDecimal.ZERO;
    private BigDecimal ingresosOtros = BigDecimal.ZERO;
    private BigDecimal entradasEfectivo = BigDecimal.ZERO;
    private BigDecimal salidasEfectivo = BigDecimal.ZERO;
    private BigDecimal efectivoEsperado = BigDecimal.ZERO;
    private BigDecimal efectivoContado;
    private BigDecimal diferencia;
    private String observaciones;
    private String estadoCaja;

    public int getIdCierre() { return idCierre; }
    public void setIdCierre(int idCierre) { this.idCierre = idCierre; }
    public LocalDateTime getFechaApertura() { return fechaApertura; }
    public void setFechaApertura(LocalDateTime fechaApertura) { this.fechaApertura = fechaApertura; }
    public LocalDateTime getFechaCierre() { return fechaCierre; }
    public void setFechaCierre(LocalDateTime fechaCierre) { this.fechaCierre = fechaCierre; }
    public long getIdUsuario() { return idUsuario; }
    public void setIdUsuario(long idUsuario) { this.idUsuario = idUsuario; }
    public String getNombreUsuario() { return nombreUsuario; }
    public void setNombreUsuario(String nombreUsuario) { this.nombreUsuario = nombreUsuario; }
    public String getNombreResponsable() { return nombreResponsable; }
    public void setNombreResponsable(String nombreResponsable) { this.nombreResponsable = nombreResponsable; }
    public BigDecimal getSaldoInicial() { return saldoInicial; }
    public void setSaldoInicial(BigDecimal saldoInicial) { this.saldoInicial = safe(saldoInicial); }
    public int getTotalFacturas() { return totalFacturas; }
    public void setTotalFacturas(int totalFacturas) { this.totalFacturas = totalFacturas; }
    public int getFacturasPagadas() { return facturasPagadas; }
    public void setFacturasPagadas(int facturasPagadas) { this.facturasPagadas = facturasPagadas; }
    public int getFacturasPendientes() { return facturasPendientes; }
    public void setFacturasPendientes(int facturasPendientes) { this.facturasPendientes = facturasPendientes; }
    public int getFacturasAnuladas() { return facturasAnuladas; }
    public void setFacturasAnuladas(int facturasAnuladas) { this.facturasAnuladas = facturasAnuladas; }
    public BigDecimal getTotalIngresos() { return totalIngresos; }
    public void setTotalIngresos(BigDecimal totalIngresos) { this.totalIngresos = safe(totalIngresos); }
    public BigDecimal getIngresosEfectivo() { return ingresosEfectivo; }
    public void setIngresosEfectivo(BigDecimal ingresosEfectivo) { this.ingresosEfectivo = safe(ingresosEfectivo); }
    public BigDecimal getIngresosTarjeta() { return ingresosTarjeta; }
    public void setIngresosTarjeta(BigDecimal ingresosTarjeta) { this.ingresosTarjeta = safe(ingresosTarjeta); }
    public BigDecimal getIngresosTransferencia() { return ingresosTransferencia; }
    public void setIngresosTransferencia(BigDecimal ingresosTransferencia) { this.ingresosTransferencia = safe(ingresosTransferencia); }
    public BigDecimal getIngresosOtros() { return ingresosOtros; }
    public void setIngresosOtros(BigDecimal ingresosOtros) { this.ingresosOtros = safe(ingresosOtros); }
    public BigDecimal getEntradasEfectivo() { return entradasEfectivo; }
    public void setEntradasEfectivo(BigDecimal entradasEfectivo) { this.entradasEfectivo = safe(entradasEfectivo); }
    public BigDecimal getSalidasEfectivo() { return salidasEfectivo; }
    public void setSalidasEfectivo(BigDecimal salidasEfectivo) { this.salidasEfectivo = safe(salidasEfectivo); }
    public BigDecimal getEfectivoEsperado() { return efectivoEsperado; }
    public void setEfectivoEsperado(BigDecimal efectivoEsperado) { this.efectivoEsperado = safe(efectivoEsperado); }
    public BigDecimal getEfectivoContado() { return efectivoContado; }
    public void setEfectivoContado(BigDecimal efectivoContado) { this.efectivoContado = efectivoContado; }
    public BigDecimal getDiferencia() { return diferencia; }
    public void setDiferencia(BigDecimal diferencia) { this.diferencia = diferencia; }
    public String getObservaciones() { return observaciones; }
    public void setObservaciones(String observaciones) { this.observaciones = observaciones; }
    public String getEstadoCaja() { return estadoCaja; }
    public void setEstadoCaja(String estadoCaja) { this.estadoCaja = estadoCaja; }

    public boolean estaAbierta() {
        return "ABIERTA".equalsIgnoreCase(estadoCaja);
    }

    private BigDecimal safe(BigDecimal val) {
        return val != null ? val : BigDecimal.ZERO;
    }
}
