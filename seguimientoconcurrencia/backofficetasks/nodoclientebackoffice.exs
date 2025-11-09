defmodule NodoClienteBackoffice do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_backoffice

  def main() do
    IO.puts("INICIANDO CLIENTE DE BACKOFFICE")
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

    tareas = lista_tareas_diarias()
    IO.puts("Enviando #{length(tareas)} tareas al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(tareas)
    end)

    case respuesta do
      {:resultados_tareas, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(tareas) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:ejecutar_tareas, tareas}})

    receive do
      {:resultados_tareas, sec, conc, speedup} -> {:resultados_tareas, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("EJECUCION SECUENCIAL COMPLETADA")
    IO.puts("EJECUCION CONCURRENTE COMPLETADA")

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Total tareas ejecutadas: #{length(resultados_sec)}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp lista_tareas_diarias() do
    [
      :reindex,
      :purge_cache,
      :build_sitemap,
      :backup_db,
      :cleanup_logs,
      :generate_reports
    ]
  end
end

NodoClienteBackoffice.main()
