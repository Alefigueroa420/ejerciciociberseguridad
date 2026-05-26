<?php

namespace App\Http\Controllers;

use App\Events\IncidenteReportado;
use App\Models\Incidente;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class IncidenteController extends Controller
{
    /**
     * Lista los incidentes del usuario autenticado.
     * Los administradores ven todos los incidentes.
     */
    public function index()
    {
        $incidentes = Auth::user()->hasRole('admin')
            ? Incidente::with('user')->latest()->paginate(15)
            : Incidente::where('user_id', Auth::id())->latest()->paginate(15);

        return view('incidentes.index', compact('incidentes'));
    }

    /**
     * Muestra el formulario para reportar un nuevo incidente.
     */
    public function create()
    {
        return view('incidentes.create');
    }

    /**
     * Almacena el nuevo incidente en la BD y dispara el evento CSIRT.
     *
     * CORRECCIÓN: el documento tenía 'nivel_alerta' => 'required|in:crítico,...'
     * con caracteres UTF-8 especiales (tilde en "crítico"). Esto puede causar
     * problemas de encoding en servidores Windows o si el archivo se guarda
     * como Latin-1. Nos aseguramos de que el archivo esté en UTF-8.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'institucion'              => ['required', 'string', 'max:255'],
            'encargado_ciberseguridad' => ['required', 'string', 'max:255'],
            'area_afectada'            => ['required', 'string', 'max:255'],
            'nivel_alerta'             => ['required', 'in:crítico,alto,medio,bajo'],
            'fecha_hora_incidente'     => ['required', 'date', 'before_or_equal:now'],
            'descripcion'              => ['nullable', 'string', 'max:2000'],
        ]);

        $incidente = Incidente::create([
            ...$validated,
            'fecha_hora_reporte' => now(),
            'user_id'            => Auth::id(),
        ]);

        // Disparar evento → EnviarReporteAlCSIRT listener
        event(new IncidenteReportado($incidente));

        return redirect()
            ->route('incidentes.index')
            ->with('success', 'Incidente reportado correctamente al CSIRT.');
    }

    /**
     * Muestra el detalle de un incidente.
     */
    public function show(Incidente $incidente)
    {
        // Usuarios normales solo pueden ver sus propios incidentes
        if (!Auth::user()->hasRole('admin') && $incidente->user_id !== Auth::id()) {
            abort(403);
        }

        return view('incidentes.show', compact('incidente'));
    }

    /**
     * Los métodos edit/update/destroy se omiten intencionalmente:
     * por marco regulatorio (Art. 11 Ley de Ciberseguridad) los
     * reportes no deberían ser modificables ni eliminables una vez
     * enviados al CSIRT. Descomentarlos solo si el negocio lo requiere.
     */
    public function edit(Incidente $incidente)
    {
        abort(403, 'Los reportes enviados al CSIRT no pueden modificarse.');
    }

    public function update(Request $request, Incidente $incidente)
    {
        abort(403, 'Los reportes enviados al CSIRT no pueden modificarse.');
    }

    public function destroy(Incidente $incidente)
    {
        abort(403, 'Los reportes enviados al CSIRT no pueden eliminarse.');
    }
}
