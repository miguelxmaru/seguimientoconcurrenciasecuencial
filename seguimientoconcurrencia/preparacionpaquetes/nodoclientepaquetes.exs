defmodule NodoClientePaquetes do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_paquetes

  defmodule Paquete do
    defstruct [:id, :peso, :fragil?]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE PAQUETES")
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

    paquetes = generar_paquetes(500)
    IO.puts("Enviando #{length(paquetes)} paquetes al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(paquetes)
    end)

    case respuesta do
      {:resultados_paquetes, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(paquetes) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:preparar_paquetes, paquetes}})

    receive do
      {:resultados_paquetes, sec, conc, speedup} -> {:resultados_paquetes, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("PREPARACION SECUENCIAL COMPLETADA")
    IO.puts("PREPARACION CONCURRENTE COMPLETADA")

    # Estadisticas
    fragiles_sec = Enum.count(resultados_sec, &String.starts_with?(&1, "P"))
    fragiles_conc = Enum.count(resultados_conc, &String.starts_with?(&1, "P"))

    IO.puts("Paquetes fragiles procesados: #{fragiles_sec}")
    IO.puts("Paquetes normales procesados: #{length(resultados_sec) - fragiles_sec}")

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Total paquetes preparados: #{length(resultados_sec)}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_paquetes(cantidad) do
    Enum.map(1..cantidad, fn i ->
      %Paquete{
        id: "PAQ_#{i}",
        peso: :rand.uniform(20) + 0.5,
        fragil?: :rand.uniform(3) == 1  # 33% son fragiles
      }
    end)
  end
end

NodoClientePaquetes.main()
