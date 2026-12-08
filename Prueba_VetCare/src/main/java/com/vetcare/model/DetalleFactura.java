package com.vetcare.model;

import java.math.BigDecimal;

public class DetalleFactura {

    // Campos de Identificación y Relación con la Factura.
    private int idDetalleFactura;
    private int idFactura;
    private boolean activo;

    // Campos de Identificación del Artículo o Servicio Cobrado.
    private int idTipoItem;
    private String tipoItemDescripcion; // El texto legible de esta clasificación ("Producto" o "Servicio").    
    private Integer idProducto; // Es tipo objeto Integer para permitir valores null cuando el renglón corresponde a un servicio.
    private Integer idServicio; // También es Integer para quedar en null cuando el renglón corresponde a un producto.    
    private String descripcionItem; // El nombre del producto o servicio cobrado (ej. "Alimento Pet Master 2kg" o "Consulta General")

    // Campos de Cálculos Económicos del Renglón
    private BigDecimal cantidad;
    private BigDecimal precioUnitario;
    private BigDecimal subtotalLinea;
    private BigDecimal descuento;
    private BigDecimal impuesto;
    private BigDecimal totalLinea;

    public int getIdDetalleFactura() {
        return idDetalleFactura;
    }

    public void setIdDetalleFactura(int idDetalleFactura) {
        this.idDetalleFactura = idDetalleFactura;
    }

    public BigDecimal getCantidad() {
        return cantidad;
    }

    public void setCantidad(BigDecimal cantidad) {
        this.cantidad = cantidad;
    }

    public BigDecimal getPrecioUnitario() {
        return precioUnitario;
    }

    public void setPrecioUnitario(BigDecimal precioUnitario) {
        this.precioUnitario = precioUnitario;
    }

    public BigDecimal getSubtotalLinea() {
        return subtotalLinea;
    }

    public void setSubtotalLinea(BigDecimal subtotalLinea) {
        this.subtotalLinea = subtotalLinea;
    }

    public BigDecimal getDescuento() {
        return descuento;
    }

    public void setDescuento(BigDecimal descuento) {
        this.descuento = descuento;
    }

    public BigDecimal getImpuesto() {
        return impuesto;
    }

    public void setImpuesto(BigDecimal impuesto) {
        this.impuesto = impuesto;
    }

    public BigDecimal getTotalLinea() {
        return totalLinea;
    }

    public void setTotalLinea(BigDecimal totalLinea) {
        this.totalLinea = totalLinea;
    }

    public int getIdTipoItem() {
        return idTipoItem;
    }

    public void setIdTipoItem(int idTipoItem) {
        this.idTipoItem = idTipoItem;
    }

    public String getTipoItemDescripcion() {
        return tipoItemDescripcion;
    }

    public void setTipoItemDescripcion(String tipoItemDescripcion) {
        this.tipoItemDescripcion = tipoItemDescripcion;
    }

    public Integer getIdServicio() {
        return idServicio;
    }

    public void setIdServicio(Integer idServicio) {
        this.idServicio = idServicio;
    }

    public Integer getIdProducto() {
        return idProducto;
    }

    public void setIdProducto(Integer idProducto) {
        this.idProducto = idProducto;
    }

    public String getDescripcionItem() {
        return descripcionItem;
    }

    public void setDescripcionItem(String descripcionItem) {
        this.descripcionItem = descripcionItem;
    }

    public int getIdFactura() {
        return idFactura;
    }

    public void setIdFactura(int idFactura) {
        this.idFactura = idFactura;
    }

    public boolean isActivo() {
        return activo;
    }

    public void setActivo(boolean activo) {
        this.activo = activo;
    }
}
