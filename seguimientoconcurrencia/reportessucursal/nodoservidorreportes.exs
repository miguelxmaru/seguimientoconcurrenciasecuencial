defmodule NodoServidorReportes do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_reportes

  def main() do
    IO.puts("INICIANDO SERVIDOR DE REPORTES")
    iniciar_nodo(@nodo_servidor)
    registrar_servicio(@nombre_proceso)
    procesar_mensajes()
  end

  defp iniciar_nodo(nombre) do
    Node.start(nombre)
    Node.set_cookie(:my_cookie)
    IO.puts("Nodo servidor: #{nombre}")
  end

  defp registrar_servicio(nombre_servicio) do
    Process.register(self(), nombre_servicio)
    IO.puts("Servicio registrado: #{nombre_servicio}")
  end

  defp procesar_mensajes() do
    receive do
      {productor, :fin} ->
        IO.puts("Recibido mensaje de fin")
        send(productor, :fin)

      {productor, {:generar_reportes, sucursales}} ->
        IO.puts("Generando reportes para #{length(sucursales)} sucursales...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> generar_secuencial(sucursales) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> generar_concurrente(sucursales) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_reportes, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp generar_reporte(sucursal) do
    :timer.sleep(Enum.random(50..120))

    total_ventas = Enum.sum(sucursal.ventas_diarias)
    promedio_ventas = total_ventas / max(length(sucursal.ventas_diarias), 1)
    top_items = sucursal.ventas_diarias |> Enum.sort(&(&1 >= &2)) |> Enum.take(3)

    IO.puts("Reporte listo Sucursal #{sucursal.id}")

    %{
      id: sucursal.id,
      total_ventas: total_ventas,
      promedio_ventas: Float.round(promedio_ventas, 2),
      top_3_items: top_items
    }
  end

  defp generar_secuencial(sucursales) do
    Enum.map(sucursales, &generar_reporte/1)
  end

  defp generar_concurrente(sucursales) do
    Enum.map(sucursales, fn sucursal ->
      Task.async(fn -> generar_reporte(sucursal) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorReportes.main()
