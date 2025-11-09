defmodule NodoServidorCocina do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_cocina

  def main() do
    IO.puts("INICIANDO SERVIDOR DE COCINA")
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

      {productor, {:preparar_lote, ordenes}} ->
        IO.puts("Preparando lote de #{length(ordenes)} ordenes...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> preparar_secuencial(ordenes) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> preparar_concurrente(ordenes) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_lote, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp preparar_orden(orden) do
    :timer.sleep(orden.prep_ms)
    "Ticket_#{orden.id}: #{orden.item} listo en #{orden.prep_ms}ms"
  end

  defp preparar_secuencial(ordenes) do
    Enum.map(ordenes, &preparar_orden/1)
  end

  defp preparar_concurrente(ordenes) do
    Enum.map(ordenes, fn orden ->
      Task.async(fn -> preparar_orden(orden) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorCocina.main()
