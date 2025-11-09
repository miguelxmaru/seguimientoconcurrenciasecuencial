defmodule NodoServidorNotificaciones do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_notificaciones

  def main() do
    IO.puts("INICIANDO SERVIDOR DE NOTIFICACIONES")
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

      {productor, {:enviar_notificaciones, notifs}} ->
        IO.puts("Enviando #{length(notifs)} notificaciones...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> enviar_secuencial(notifs) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> enviar_concurrente(notifs) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_notificaciones, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp enviar_notificacion(notif) do
    tiempo = case notif.canal do
      :email -> 80
      :push -> 40
      :sms -> 60
      _ -> 50
    end

    :timer.sleep(tiempo)
    IO.puts("Enviada a user #{notif.usuario} (canal #{notif.canal})")
    {notif.usuario, notif.canal}
  end

  defp enviar_secuencial(notifs) do
    Enum.map(notifs, &enviar_notificacion/1)
  end

  defp enviar_concurrente(notifs) do
    Enum.map(notifs, fn notif ->
      Task.async(fn -> enviar_notificacion(notif) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorNotificaciones.main()
