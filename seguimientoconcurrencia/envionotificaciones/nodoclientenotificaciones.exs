defmodule NodoClienteNotificaciones do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_notificaciones

  defmodule Notif do
    defstruct [:canal, :usuario, :plantilla]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE NOTIFICACIONES")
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

    notifs = generar_notificaciones(1_000)
    IO.puts("Enviando #{length(notifs)} notificaciones al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(notifs)
    end)

    case respuesta do
      {:resultados_notificaciones, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(notifs) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:enviar_notificaciones, notifs}})

    receive do
      {:resultados_notificaciones, sec, conc, speedup} -> {:resultados_notificaciones, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("ENVIO SECUENCIAL COMPLETADO")
    IO.puts("ENVIO CONCURRENTE COMPLETADO")

    # Estadisticas por canal
    estadisticas_sec = Enum.group_by(resultados_sec, fn {_, canal} -> canal end, fn _ -> 1 end)
    estadisticas_conc = Enum.group_by(resultados_conc, fn {_, canal} -> canal end, fn _ -> 1 end)

    IO.puts("Estadisticas secuencial:")
    Enum.each(estadisticas_sec, fn {canal, lista} ->
      IO.puts("  #{canal}: #{length(lista)}")
    end)

    IO.puts("Estadisticas concurrente:")
    Enum.each(estadisticas_conc, fn {canal, lista} ->
      IO.puts("  #{canal}: #{length(lista)}")
    end)

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Total notificaciones enviadas: #{length(resultados_sec)}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_notificaciones(cantidad) do
    usuarios = ["ana", "pedro", "maria", "carlos", "lucia", "juan", "sofia", "luis"]
    canales = [:email, :push, :sms]
    plantillas = ["welcome", "promo", "alert", "receipt", "reminder"]

    Enum.map(1..cantidad, fn i ->
      %Notif{
        canal: Enum.random(canales),
        usuario: "user_#{i}_#{Enum.random(usuarios)}",
        plantilla: Enum.random(plantillas)
      }
    end)
  end
end

NodoClienteNotificaciones.main()
