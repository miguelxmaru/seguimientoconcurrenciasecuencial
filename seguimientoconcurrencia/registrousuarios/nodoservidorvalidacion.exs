defmodule NodoServidorValidacion do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_validacion

  def main() do
    IO.puts("INICIANDO SERVIDOR DE VALIDACION")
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

      {productor, {:validar_usuarios, usuarios}} ->
        IO.puts("Validando #{length(usuarios)} usuarios...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> validar_secuencial(usuarios) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> validar_concurrente(usuarios) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_validacion, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp validar_usuario(usuario) do
    :timer.sleep(Enum.random(3..10))

    errores = []
    |> validar_email(usuario.email)
    |> validar_edad(usuario.edad)
    |> validar_nombre(usuario.nombre)

    if Enum.empty?(errores) do
      {usuario.email, :ok}
    else
      {usuario.email, {:error, errores}}
    end
  end

  defp validar_email(errores, email) do
    if String.contains?(email, "@") do
      errores
    else
      ["email debe contener @"] ++ errores
    end
  end

  defp validar_edad(errores, edad) do
    if is_integer(edad) and edad >= 0 do
      errores
    else
      ["edad debe ser >= 0"] ++ errores
    end
  end

  defp validar_nombre(errores, nombre) do
    if is_binary(nombre) and String.length(nombre) > 0 do
      errores
    else
      ["nombre no puede estar vacio"] ++ errores
    end
  end

  defp validar_secuencial(usuarios) do
    Enum.map(usuarios, &validar_usuario/1)
  end

  defp validar_concurrente(usuarios) do
    Enum.map(usuarios, fn usuario ->
      Task.async(fn -> validar_usuario(usuario) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorValidacion.main()
