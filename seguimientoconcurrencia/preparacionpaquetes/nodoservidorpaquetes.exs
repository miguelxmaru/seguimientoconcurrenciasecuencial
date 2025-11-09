defmodule NodoServidorPaquetes do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_paquetes

  def main() do
    IO.puts("INICIANDO SERVIDOR DE PAQUETES")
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

      {productor, {:preparar_paquetes, paquetes}} ->
        IO.puts("Preparando #{length(paquetes)} paquetes...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> preparar_secuencial(paquetes) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> preparar_concurrente(paquetes) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_paquetes, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp preparar_paquete(paquete) do
    # Etiquetar
    :timer.sleep(20)
    IO.puts("Etiquetado paquete #{paquete.id}")

    # Pesar
    :timer.sleep(15)
    IO.puts("Pesado paquete #{paquete.id}: #{paquete.peso}kg")

    # Embalar (solo si es fragil)
    if paquete.fragil? do
      :timer.sleep(25)
      IO.puts("Embalado especial paquete #{paquete.id}")
    end

    IO.puts("LISTO paquete #{paquete.id}")
    paquete.id
  end

  defp preparar_secuencial(paquetes) do
    Enum.map(paquetes, &preparar_paquete/1)
  end

  defp preparar_concurrente(paquetes) do
    Enum.map(paquetes, fn paquete ->
      Task.async(fn -> preparar_paquete(paquete) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorPaquetes.main()
