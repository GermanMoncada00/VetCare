package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Paciente;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class PacienteDAO {

    public List<Paciente> listar(boolean incluirInactivos) throws SQLException {
        List<Paciente> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(mapCompleto(rs));
                }
            }
        }
        return lista;
    }

    public List<Paciente> buscar(String termino, boolean incluirInactivos) throws SQLException {
        List<Paciente> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_buscar(?, ?)}")) {
            cs.setString(1, termino);
            cs.setInt(2, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Paciente p = new Paciente();
                    p.setCodigoPaciente(rs.getString("codigo_paciente"));
                    p.setNombre(rs.getString("nombre"));
                    p.setApellido(rs.getString("apellido"));
                    Date d = rs.getDate("fecha_nacimiento");
                    if (d != null) {
                        p.setFechaNacimiento(d.toLocalDate());
                    }
                    p.setPesoKg(rs.getBigDecimal("peso_kg"));
                    p.setActivo(rs.getInt("activo") == 1);
                    p.setIdCliente(rs.getString("id_cliente"));
                    p.setNombreCliente(rs.getString("nombre_cliente"));
                    p.setNombreEspecie(rs.getString("nombre_especie"));
                    p.setNombreRaza(rs.getString("nombre_raza"));
                    p.setNombreSexo(rs.getString("nombre_sexo"));
                    p.setNombreEstadoPaciente(rs.getString("nombre_estado_paciente"));
                    lista.add(p);
                }
            }
        }
        return lista;
    }

    public Paciente obtenerPorId(String codigoPaciente) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_obtener_por_id(?)}")) {
            cs.setString(1, codigoPaciente);
            try (ResultSet rs = cs.executeQuery()) {
                if (rs.next()) {
                    return mapCompleto(rs);
                }
            }
        }
        return null;
    }

    public String insertar(Paciente p) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_insertar(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, p.getCodigoPaciente());
            cs.setString(2, p.getNombre());
            cs.setString(3, p.getApellido());
            if (p.getFechaNacimiento() != null) {
                cs.setDate(4, Date.valueOf(p.getFechaNacimiento()));
            } else {
                cs.setNull(4, Types.DATE);
            }
            if (p.getPesoKg() != null) {
                cs.setBigDecimal(5, p.getPesoKg());
            } else {
                cs.setNull(5, Types.DECIMAL);
            }
            cs.setInt(6, p.isNacimientoEstimado() ? 1 : 0);
            cs.setString(7, p.getDescripcion());
            cs.setString(8, p.getIdCliente());
            cs.setInt(9, p.getIdRaza());
            cs.setInt(10, p.getIdSexo());
            cs.setInt(11, p.getIdColor());
            cs.setInt(12, p.getIdEstadoEsterilizacion());
            cs.setInt(13, p.getIdEstadoPaciente());
            cs.registerOutParameter(14, Types.VARCHAR);
            cs.execute();
            return cs.getString(14);
        }
    }

    public void actualizar(Paciente p) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_actualizar(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, p.getCodigoPaciente());
            cs.setString(2, p.getNombre());
            cs.setString(3, p.getApellido());
            if (p.getFechaNacimiento() != null) {
                cs.setDate(4, Date.valueOf(p.getFechaNacimiento()));
            } else {
                cs.setNull(4, Types.DATE);
            }
            if (p.getPesoKg() != null) {
                cs.setBigDecimal(5, p.getPesoKg());
            } else {
                cs.setNull(5, Types.DECIMAL);
            }
            cs.setInt(6, p.isNacimientoEstimado() ? 1 : 0);
            cs.setString(7, p.getDescripcion());
            cs.setString(8, p.getIdCliente());
            cs.setInt(9, p.getIdRaza());
            cs.setInt(10, p.getIdSexo());
            cs.setInt(11, p.getIdColor());
            cs.setInt(12, p.getIdEstadoEsterilizacion());
            cs.setInt(13, p.getIdEstadoPaciente());
            cs.execute();
        }
    }

    public void eliminar(String codigoPaciente) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_eliminar(?)}")) {
            cs.setString(1, codigoPaciente);
            cs.execute();
        }
    }

    public void restaurar(String codigoPaciente) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_paciente_restaurar(?)}")) {
            cs.setString(1, codigoPaciente);
            cs.execute();
        }
    }

    private Paciente mapCompleto(ResultSet rs) throws SQLException {
        Paciente p = new Paciente();
        p.setCodigoPaciente(rs.getString("codigo_paciente"));
        p.setNombre(rs.getString("nombre"));
        p.setApellido(rs.getString("apellido"));
        Date d = rs.getDate("fecha_nacimiento");
        if (d != null) {
            p.setFechaNacimiento(d.toLocalDate());
        }
        p.setPesoKg(rs.getBigDecimal("peso_kg"));
        p.setNacimientoEstimado(rs.getInt("nacimiento_estimado") == 1);
        p.setDescripcion(rs.getString("descripcion"));
        p.setActivo(rs.getInt("activo") == 1);
        p.setIdCliente(rs.getString("id_cliente"));
        p.setNombreCliente(rs.getString("nombre_cliente"));
        p.setIdEspecie(rs.getInt("id_especie"));
        p.setNombreEspecie(rs.getString("nombre_especie"));
        p.setIdRaza(rs.getInt("id_raza"));
        p.setNombreRaza(rs.getString("nombre_raza"));
        p.setIdSexo(rs.getInt("id_sexo"));
        p.setNombreSexo(rs.getString("nombre_sexo"));
        p.setIdColor(rs.getInt("id_color"));
        p.setNombreColor(rs.getString("nombre_color"));
        p.setIdEstadoEsterilizacion(rs.getInt("id_estado_esterilizacion"));
        p.setNombreEstadoEsterilizacion(rs.getString("nombre_estado_esterilizacion"));
        p.setIdEstadoPaciente(rs.getInt("id_estado_paciente"));
        p.setNombreEstadoPaciente(rs.getString("nombre_estado_paciente"));
        return p;
    }
}
