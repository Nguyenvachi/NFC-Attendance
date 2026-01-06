<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\Shift;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ShiftController extends Controller
{
    /**
     * Lấy danh sách tất cả shifts (Manager/Admin)
     * GET /api/shifts
     */
    public function index()
    {
        $shifts = Shift::all();
        return response()->json([
            'status' => 'success',
            'data' => $shifts
        ]);
    }

    /**
     * Tạo shift mới (Manager/Admin)
     * POST /api/shifts
     */
    public function store(Request $request)
    {
        $code = strtoupper(Str::random(8));

        $shift = Shift::create([
            'name' => $request->name,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'code' => $code,
            'latitude' => $request->latitude ?? null,
            'longitude' => $request->longitude ?? null,
            'radius' => $request->radius ?? 100,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Tạo ca làm việc thành công',
            'data' => $shift
        ], 201);
    }
}
