package com.vetcare.model;

import java.math.BigDecimal;

public class Servicio {

    // Campos de Identificación y Características del Servicio
    private int idServicio;
    private String nombreServicio;
    private String descripcion; // Detalles sobre qué incluye la atención, duración aproximada o condiciones previas.

    // Campos de Tarifa y Control de Disponibilidad
    private BigDecimal precio;
    private boolean estado;

    public int getIdServicio() {
        return idServicio;
    }

    public void setIdServicio(int idServicio) {
        this.idServicio = idServicio;
    }

    public String getNombreServicio() {
        return nombreServicio;
    }

    public void setNombreServicio(String nombreServicio) {
        this.nombreServicio = nombreServicio;
    }

    public String getDescripcion() {
        return descripcion;
    }

    public void setDescripcion(String descripcion) {
        this.descripcion = descripcion;
    }

    public BigDecimal getPrecio() {
        return precio;
    }

    public void setPrecio(BigDecimal precio) {
        this.precio = precio;
    }

    public boolean isEstado() {
        return estado;
    }

    public void setEstado(boolean estado) {
        this.estado = estado;
    }

    @Override
    public String toString() {
        return nombreServicio + " (L. " + precio + ")";
    }
}
