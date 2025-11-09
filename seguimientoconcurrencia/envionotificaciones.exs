defmodule EnvioNotificaciones do
  defmodule Notif do
    defstruct [:canal, :usuario, :plantilla]
  end

  # Costos de envío por canal (ms)
  def costo_canal(:email), do: 80
  def costo_canal(:push), do: 40
  def costo_canal(:sms), do: 60

  def enviar_notificacion(%Notif{canal: canal, usuario: usuario}) do
    tiempo = costo_canal(canal)
    :timer.sleep(tiempo)
    IO.puts("Enviada a user #{usuario} (canal #{canal})")
    {usuario, canal}
  end

  # Versión secuencial
  def enviar_secuencial(notifs) do
    Enum.map(notifs, &enviar_notificacion/1)
  end

  # Versión concurrente
  def enviar_concurrente(notifs) do
    Enum.map(notifs, fn notif ->
      Task.async(fn -> enviar_notificacion(notif) end)
    end)
    |> Task.await_many()
  end

  def lista_notificaciones do
    [
      %Notif{canal: :email, usuario: "ana", plantilla: "welcome"},
      %Notif{canal: :push, usuario: "pedro", plantilla: "promo"},
      %Notif{canal: :sms, usuario: "maria", plantilla: "alert"},
      %Notif{canal: :email, usuario: "carlos", plantilla: "receipt"},
      %Notif{canal: :push, usuario: "lucia", plantilla: "reminder"}
    ]
  end

  def iniciar do
    notifs = lista_notificaciones()

    IO.puts("ENVÍO SECUENCIAL:")
    {tiempo_sec, _} = :timer.tc(fn -> enviar_secuencial(notifs) end)

    IO.puts("\nENVÍO CONCURRENTE:")
    {tiempo_conc, _} = :timer.tc(fn -> enviar_concurrente(notifs) end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("\nSpeedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

EnvioNotificaciones.iniciar()
