defmodule NodoClienteValidacion do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_validacion

  defmodule User do
    defstruct [:email, :edad, :nombre]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE VALIDACION")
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

    usuarios = generar_usuarios(5_000)
    IO.puts("Enviando #{length(usuarios)} usuarios al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(usuarios)
    end)

    case respuesta do
      {:resultados_validacion, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(usuarios) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:validar_usuarios, usuarios}})

    receive do
      {:resultados_validacion, sec, conc, speedup} -> {:resultados_validacion, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("PRIMEROS 10 RESULTADOS SECUENCIAL:")
    Enum.take(resultados_sec, 10)
    |> Enum.each(fn {email, resultado} ->
      case resultado do
        :ok -> IO.puts("  ✅ #{email}: VALIDO")
        {:error, errores} -> IO.puts("  ❌ #{email}: #{inspect(errores)}")
      end
    end)

    IO.puts("PRIMEROS 10 RESULTADOS CONCURRENTE:")
    Enum.take(resultados_conc, 10)
    |> Enum.each(fn {email, resultado} ->
      case resultado do
        :ok -> IO.puts("  ✅ #{email}: VALIDO")
        {:error, errores} -> IO.puts("  ❌ #{email}: #{inspect(errores)}")
      end
    end)

    # Estadisticas
    validos = Enum.count(resultados_sec, fn {_, resultado} -> resultado == :ok end)
    invalidos = length(resultados_sec) - validos

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Usuarios validos: #{validos}")
    IO.puts("Usuarios invalidos: #{invalidos}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_usuarios(cantidad) do
    nombres = ["Ana", "Pedro", "Maria", "Carlos", "Lucia", "Juan", "Sofia", "Luis"]
    dominios = ["gmail.com", "hotmail.com", "yahoo.com", "outlook.com"]

    Enum.map(1..cantidad, fn i ->
      email = if :rand.uniform(10) == 1 do
        "usuario#{i}"  # Email invalido
      else
        "usuario#{i}@#{Enum.random(dominios)}"
      end

      edad = if :rand.uniform(20) == 1 do
        -:rand.uniform(10)  # Edad invalida
      else
        :rand.uniform(80)
      end

      nombre = if :rand.uniform(15) == 1 do
        ""  # Nombre vacio
      else
        Enum.random(nombres)
      end

      %User{email: email, edad: edad, nombre: nombre}
    end)
  end
end

NodoClienteValidacion.main()
