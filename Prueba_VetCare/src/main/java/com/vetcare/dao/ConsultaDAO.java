package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Consulta;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class ConsultaDAO {

    public List<Consulta> listar(boolean incluirInactivos) throws SQLException {
        List<Consulta> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_consulta_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Consulta c = new Consulta();
                    c.setIdConsulta(rs.getInt("id_consulta"));
                    Timestamp ts = rs.getTimestamp("fecha_consulta");
                    if (ts != null) {
                        c.setFechaConsulta(ts.toLocalDateTime());
                    }
                    c.setPesoActual(rs.getBigDecimal("peso_actual"));
                    c.setTemperatura(rs.getBigDecimal("temperatura"));
                    c.setSintomas(rs.getString("sintomas"));
                    c.setObservaciones(rs.getString("observaciones"));
                    int idCita = rs.getInt("id_cita");
                    c.setIdCita(rs.wasNull() ? null : idCita);
                    c.setIdPaciente(rs.getString("id_paciente"));
                    c.setNombrePaciente(rs.getString("nombre_paciente"));
                    c.setNombreCliente(rs.getString("nombre_cliente"));
                    c.setActivo(rs.getInt("activo") == 1);
                    lista.add(c);
                }
            }
        }
        return lista;
    }

    public int insertar(Consulta c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_consulta_insertar(?, ?, ?, ?, ?, ?, ?)}")) {
            if (c.getPesoActual() != null) {
                cs.setBigDecimal(1, c.getPesoActual());
            } else {
                cs.setNull(1, Types.DECIMAL);
            }
            if (c.getTemperatura() != null) {
                cs.setBigDecimal(2, c.getTemperatura());
            } else {
                cs.setNull(2, Types.DECIMAL);
            }
            cs.setString(3, c.getSintomas());
            cs.setString(4, c.getObservaciones());
            if (c.getIdCita() != null) {
                cs.setInt(5, c.getIdCita());
            } else {
                cs.setNull(5, Types.INTEGER);
            }
            cs.setString(6, c.getIdPaciente());
            cs.registerOutParameter(7, Types.INTEGER);
            cs.execute();
            return cs.getInt(7);
        }
    }

    public void actualizar(Consulta c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_consulta_actualizar(?, ?, ?, ?, ?)}")) {
            cs.setInt(1, c.getIdConsulta());
            if (c.getPesoActual() != null) {
                cs.setBigDecimal(2, c.getPesoActual());
            } else {
                cs.setNull(2, Types.DECIMAL);
            }
            if (c.getTemperatura() != null) {
                cs.setBigDecimal(3, c.getTemperatura());
            } else {
                cs.setNull(3, Types.DECIMAL);
            }
            cs.setString(4, c.getSintomas());
            cs.setString(5, c.getObservaciones());
            cs.execute();
        }
    }

    public void eliminar(int idConsulta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_consulta_eliminar(?)}")) {
            cs.setInt(1, idConsulta);
            cs.execute();
        }
    }

    public void restaurar(int idConsulta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_consulta_restaurar(?)}")) {
            cs.setInt(1, idConsulta);
            cs.execute();
        }
    }

    // --- Diagnósticos de consulta ---
    public List<String[]> listarDiagnosticos(int idConsulta) throws SQLException {
        List<String[]> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_diagnostico_listar_por_consulta(?, 0)}")) {
            cs.setInt(1, idConsulta);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(new String[]{
                        String.valueOf(rs.getInt("id_diagnostico")),
                        rs.getString("tipo_diagnostico") != null ? rs.getString("tipo_diagnostico") : "General",
                        rs.getString("descripcion")
                    });
                }
            }
        }
        return lista;
    }

    public void insertarDiagnostico(String descripcion, String tipo, int idConsulta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_diagnostico_insertar(?, ?, ?, ?)}")) {
            cs.setString(1, descripcion);
            cs.setString(2, tipo);
            cs.setInt(3, idConsulta);
            cs.registerOutParameter(4, Types.INTEGER);
            cs.execute();
        }
    }

    public void eliminarDiagnostico(int idDiagnostico) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_diagnostico_eliminar(?)}")) {
            cs.setInt(1, idDiagnostico);
            cs.execute();
        }
    }

    // --- Tratamientos de consulta ---
    public List<String[]> listarTratamientos(int idConsulta) throws SQLException {
        List<String[]> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_tratamiento_medicamento_listar_por_consulta(?, 0)}")) {
            cs.setInt(1, idConsulta);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(new String[]{
                        String.valueOf(rs.getInt("id_tratamiento_medicamento")),
                        rs.getString("nombre_medicamento"),
                        rs.getString("dosis"),
                        rs.getString("frecuencia"),
                        rs.getInt("duracion_dias") + " días"
                    });
                }
            }
        }
        return lista;
    }

    public void insertarTratamiento(String dosis, int duracionDias, String frecuencia, int idMedicamento, int idConsulta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_tratamiento_medicamento_insertar(?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, dosis);
            cs.setInt(2, duracionDias);
            cs.setString(3, frecuencia);
            cs.setInt(4, idMedicamento);
            cs.setInt(5, idConsulta);
            cs.registerOutParameter(6, Types.INTEGER);
            cs.execute();
        }
    }

    // --- Vacunaciones ---
    public List<String[]> listarVacunacionesPaciente(String idPaciente) throws SQLException {
        List<String[]> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_vacunaciones_listar_por_paciente(?, 0)}")) {
            cs.setString(1, idPaciente);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Date prox = rs.getDate("proxima_dosis");
                    lista.add(new String[]{
                        String.valueOf(rs.getInt("id_aplicacion")),
                        rs.getString("nombre_vacuna"),
                        String.valueOf(rs.getDate("fecha_aplicacion")),
                        prox != null ? prox.toString() : "-",
                        rs.getString("lote") != null ? rs.getString("lote") : "-"
                    });
                }
            }
        }
        return lista;
    }

    public void insertarVacunacion(LocalDate fecha, LocalDate proxima, String lote,
            String idPaciente, int idVacuna, int idVeterinario, int idConsulta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_vacunaciones_insertar(?, ?, ?, ?, ?, ?, ?, ?)}")) {
            if (fecha != null) {
                cs.setDate(1, Date.valueOf(fecha));
            } else {
                cs.setNull(1, Types.DATE);
            }
            if (proxima != null) {
                cs.setDate(2, Date.valueOf(proxima));
            } else {
                cs.setNull(2, Types.DATE);
            }
            cs.setString(3, lote);
            cs.setString(4, idPaciente);
            cs.setInt(5, idVacuna);
            cs.setInt(6, idVeterinario);
            cs.setInt(7, idConsulta);
            cs.registerOutParameter(8, Types.INTEGER);
            cs.execute();
        }
    }
}
