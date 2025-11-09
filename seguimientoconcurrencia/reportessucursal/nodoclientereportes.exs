defmodule NodoClienteReportes do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_reportes

  defmodule Sucursal do
    defstruct [:id, :ventas_diarias]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE REPORTES")
    iniciar_nodo(@nodo_cliente)
    case establecer_conexion(@nodo_servidor) do
      true -> iniciar_produccion()
      false -> IO.puts("No se pudo conectar con el servidor")
    end
  end

  defp iniciar_nodo(nombre) do
    Node.start(nombre)
    Node.set_cookie(:my_cookie)
    IO.puts("Nodo cliente: #{nombre}")
  end

  defp establecer_conexion(nodo_remoto) do
    Node.connect(nodo_remoto)
  end

  defp iniciar_produccion() do
    IO.puts("Conectado al servidor #{@nodo_servidor}")

    sucursales = lista_sucursales()
    IO.puts("Enviando #{length(sucursales)} sucursales al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(sucursales)
    end)

    case respuesta do
      {:resultados_reportes, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(sucursales) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:generar_reportes, sucursales}})

    receive do
      {:resultados_reportes, sec, conc, speedup} -> {:resultados_reportes, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("RESULTADOS SECUENCIAL:")
    Enum.each(resultados_sec, fn reporte ->
      IO.puts("  Sucursal #{reporte.id}:")
      IO.puts("    Total: $#{reporte.total_ventas}")
      IO.puts("    Promedio: $#{reporte.promedio_ventas}")
      IO.puts("    Top 3: #{inspect(reporte.top_3_items)}")
    end)

    IO.puts("RESULTADOS CONCURRENTE:")
    Enum.each(resultados_conc, fn reporte ->
      IO.puts("  Sucursal #{reporte.id}:")
      IO.puts("    Total: $#{reporte.total_ventas}")
      IO.puts("    Promedio: $#{reporte.promedio_ventas}")
      IO.puts("    Top 3: #{inspect(reporte.top_3_items)}")
    end)

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp lista_sucursales() do
    [
      %Sucursal{id: "S001", ventas_diarias: [1200, 850, 2300, 1500, 1800, 950, 2100]},
      %Sucursal{id: "S002", ventas_diarias: [800, 1200, 650, 900, 1100, 1300, 750]},
      %Sucursal{id: "S003", ventas_diarias: [3000, 2500, 2800, 3200, 1900, 2700, 3100]},
      %Sucursal{id: "S004", ventas_diarias: [500, 700, 600, 800, 750, 650, 900]},
      %Sucursal{id: "S005", ventas_diarias: [1500, 1800, 2200, 1700, 1900, 1600, 2100]}
    ]
  end
end

NodoClienteReportes.main()
