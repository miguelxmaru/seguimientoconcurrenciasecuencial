defmodule ValidacionUsuarios do
  defmodule User do
    defstruct [:email, :edad, :nombre]
  end

  def validar_usuario(%User{email: email, edad: edad, nombre: nombre}) do

    :timer.sleep(Enum.random(3..10))

    errores = []
    |> validar_email(email)
    |> validar_edad(edad)
    |> validar_nombre(nombre)

    if Enum.empty?(errores) do
      {email, :ok}
    else
      {email, {:error, errores}}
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
      ["nombre no puede estar vacío"] ++ errores
    end
  end

  # Versión secuencial
  def validar_secuencial(usuarios) do
    Enum.map(usuarios, &validar_usuario/1)
  end

  # Versión concurrente
  def validar_concurrente(usuarios) do
    Enum.map(usuarios, fn usuario ->
      Task.async(fn -> validar_usuario(usuario) end)
    end)
    |> Task.await_many()
  end

  # Lista de ejemplo con usuarios válidos e inválidos
  def lista_usuarios_ejemplo do
    [
      %User{email: "ana@gmail.com", edad: 25, nombre: "Ana García"},
      %User{email: "pedro@hotmail.com", edad: -5, nombre: "Pedro López"}, # Edad inválida
      %User{email: "maria.com", edad: 30, nombre: "María"}, # Email inválido
      %User{email: "carlos@yahoo.com", edad: 40, nombre: ""}, # Nombre vacío
      %User{email: "lucia@outlook.com", edad: 22, nombre: "Lucía Martínez"},
      %User{email: "juan", edad: 35, nombre: "Juan Pérez"}, # Email sin @
      %User{email: "sofia@gmail.com", edad: 28, nombre: "Sofía"}
    ]
  end

  # Generar muchos usuarios para el benchmark
  defp generar_usuarios_grandes(cantidad) do
    nombres_validos = ["Ana", "Pedro", "María", "Carlos", "Lucía", "Juan", "Sofía", "Luis", "Elena"]
    dominios = ["gmail.com", "hotmail.com", "yahoo.com", "outlook.com"]

    Enum.map(1..cantidad, fn i ->
      email = if :rand.uniform(10) == 1 do
        # 10% de emails inválidos
        "usuario#{i}"
      else
        "usuario#{i}@#{Enum.random(dominios)}"
      end

      edad = if :rand.uniform(20) == 1 do
        # 5% de edades inválidas
        -:rand.uniform(10)
      else
        :rand.uniform(80)
      end

      nombre = if :rand.uniform(15) == 1 do
        # ~7% de nombres vacíos
        ""
      else
        Enum.random(nombres_validos)
      end

      %User{email: email, edad: edad, nombre: nombre}
    end)
  end

  def iniciar do
    # Ejemplo pequeño para mostrar resultados
    usuarios_ejemplo = lista_usuarios_ejemplo()

    IO.puts("VALIDACIÓN DE USUARIOS")

    IO.puts("\nUSUARIOS A VALIDAR:")
    Enum.each(usuarios_ejemplo, fn %User{email: email, edad: edad, nombre: nombre} ->
      IO.puts("  #{email} | #{edad} años | '#{nombre}'")
    end)

    IO.puts("\n" |> String.duplicate(3))
    IO.puts("VALIDACIÓN SECUENCIAL:")
    resultados_sec = validar_secuencial(usuarios_ejemplo)
    Enum.each(resultados_sec, fn {email, resultado} ->
      case resultado do
        :ok -> IO.puts("  #{email}: VÁLIDO")
        {:error, errores} -> IO.puts(" #{email}: #{inspect(errores)}")
      end
    end)

    IO.puts("\n" |> String.duplicate(3))
    IO.puts("VALIDACIÓN CONCURRENTE:")
    resultados_conc = validar_concurrente(usuarios_ejemplo)
    Enum.each(resultados_conc, fn {email, resultado} ->
      case resultado do
        :ok -> IO.puts("  #{email}: VÁLIDO")
        {:error, errores} -> IO.puts("  #{email}: #{inspect(errores)}")
      end
    end)

    # Benchmark con muchos usuarios
    IO.puts("BENCHMARK CON 5,000 USUARIOS:")

    usuarios_grandes = generar_usuarios_grandes(5000)

    {tiempo_sec, _} = :timer.tc(fn -> validar_secuencial(usuarios_grandes) end)
    {tiempo_conc, _} = :timer.tc(fn -> validar_concurrente(usuarios_grandes) end)

    speedup = tiempo_sec / tiempo_conc

    IO.puts("Tiempo secuencial: #{tiempo_sec / 1000} ms")
    IO.puts("Tiempo concurrente: #{tiempo_conc / 1000} ms")
    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Total usuarios validados: #{length(usuarios_grandes)}")

    # Estadísticas de validación
    resultados_finales = validar_concurrente(usuarios_grandes)
    validos = Enum.count(resultados_finales, fn {_, resultado} -> resultado == :ok end)
    invalidos = length(usuarios_grandes) - validos

    IO.puts("Usuarios válidos: #{validos}")
    IO.puts("Usuarios inválidos: #{invalidos}")
  end
end

ValidacionUsuarios.iniciar()
