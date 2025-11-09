defmodule NodoClienteResenas do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_resenas

  defmodule Review do
    defstruct [:id, :texto]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE RESENAS")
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

    resenas = generar_resenas(10_000)
    IO.puts("Enviando #{length(resenas)} resenas al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(resenas)
    end)

    case respuesta do
      {:resultados_resenas, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(resenas) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:limpiar_resenas, resenas}})

    receive do
      {:resultados_resenas, sec, conc, speedup} -> {:resultados_resenas, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("PRIMEROS 5 RESULTADOS SECUENCIAL:")
    Enum.take(resultados_sec, 5)
    |> Enum.each(fn {id, texto} -> IO.puts("  #{id}: #{String.slice(texto, 0..50)}...") end)

    IO.puts("PRIMEROS 5 RESULTADOS CONCURRENTE:")
    Enum.take(resultados_conc, 5)
    |> Enum.each(fn {id, texto} -> IO.puts("  #{id}: #{String.slice(texto, 0..50)}...") end)

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Total resenas procesadas: #{length(resultados_sec)}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_resenas(cantidad) do
    textos_base = [
      "Excelente producto de alta calidad que superó mis expectativas totalmente recomendado",
      "Muy mala experiencia el artículo llegó dañado y el servicio fue pésimo no lo recomiendo",
      "Bueno cumple su función pero nada extraordinario relación calidad precio aceptable",
      "Increíble volvería a comprar sin dudarlo envío rápido y producto perfecto",
      "Regular podría mejorar en varios aspectos pero aceptable para el precio"
    ]

    Enum.map(1..cantidad, fn i ->
      texto = Enum.random(textos_base) <> " resena numero #{i}"
      %Review{id: i, texto: texto}
    end)
  end
end

NodoClienteResenas.main()
