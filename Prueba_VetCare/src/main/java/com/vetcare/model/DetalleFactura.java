package com.vetcare.model;

import java.math.BigDecimal;

public class DetalleFactura {
    private int idDetalleFactura;
    private BigDecimal cantidad;
    private BigDecimal precioUnitario;
    private BigDecimal subtotalLinea;
    private BigDecimal descuento;
    private BigDecimal impuesto;
    private BigDecimal totalLinea;
    private int idTipoItem;
    private String tipoItemDescripcion;
    private Integer idServicio;
    private Integer idProducto;
    private String descripcionItem;
    private int idFactura;
    private boolean activo;

    public int getIdDetalleFactura() { return idDetalleFactura; }
    public void setIdDetalleFactura(int idDetalleFactura) { this.idDetalleFactura = idDetalleFactura; }
    public BigDecimal getCantidad() { return cantidad; }
    public void setCantidad(BigDecimal cantidad) { this.cantidad = cantidad; }
    public BigDecimal getPrecioUnitario() { return precioUnitario; }
    public void setPrecioUnitario(BigDecimal precioUnitario) { this.precioUnitario = precioUnitario; }
    public BigDecimal getSubtotalLinea() { return subtotalLinea; }
    public void setSubtotalLinea(BigDecimal subtotalLinea) { this.subtotalLinea = subtotalLinea; }
    public BigDecimal getDescuento() { return descuento; }
    public void setDescuento(BigDecimal descuento) { this.descuento = descuento; }
    public BigDecimal getImpuesto() { return impuesto; }
    public void setImpuesto(BigDecimal impuesto) { this.impuesto = impuesto; }
    public BigDecimal getTotalLinea() { return totalLinea; }
    public void setTotalLinea(BigDecimal totalLinea) { this.totalLinea = totalLinea; }
    public int getIdTipoItem() { return idTipoItem; }
    public void setIdTipoItem(int idTipoItem) { this.idTipoItem = idTipoItem; }
    public String getTipoItemDescripcion() { return tipoItemDescripcion; }
    public void setTipoItemDescripcion(String tipoItemDescripcion) { this.tipoItemDescripcion = tipoItemDescripcion; }
    public Integer getIdServicio() { return idServicio; }
    public void setIdServicio(Integer idServicio) { this.idServicio = idServicio; }
    public Integer getIdProducto() { return idProducto; }
    public void setIdProducto(Integer idProducto) { this.idProducto = idProducto; }
    public String getDescripcionItem() { return descripcionItem; }
    public void setDescripcionItem(String descripcionItem) { this.descripcionItem = descripcionItem; }
    public int getIdFactura() { return idFactura; }
    public void setIdFactura(int idFactura) { this.idFactura = idFactura; }
    public boolean isActivo() { return activo; }
    public void setActivo(boolean activo) { this.activo = activo; }
}
