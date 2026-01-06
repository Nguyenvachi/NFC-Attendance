<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\Shift;
use Illuminate\Http\Request;
use Carbon\Carbon;

class AttendanceController extends Controller
{
    /**
     * Điểm danh (Staff)
     * POST /api/attendance
     */
    public function store(Request $request)
    {
        $shift = Shift::where('code', $request->code)->first();

        if (!$shift) {
            return response()->json([
                'status' => 'error',
                'message' => 'Mã QR không hợp lệ'
            ], 404);
        }

        // THÊM MỚI: Kiểm tra GPS nếu ca làm việc có thiết lập vị trí
        if ($shift->latitude && $shift->longitude) {
            if (!$request->latitude || !$request->longitude) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Vui lòng bật GPS để điểm danh'
                ], 400);
            }

            $distance = $shift->calculateDistance(
                $request->latitude,
                $request->longitude
            );

            if ($distance > $shift->radius) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Bạn đang ở quá xa địa điểm làm việc',
                    'data' => [
                        'distance' => round($distance, 2),
                        'max_distance' => $shift->radius
                    ]
                ], 403);
            }
        }

        $attendance = Attendance::create([
            'user_id' => $request->user()->id,
            'shift_id' => $shift->id,
            'check_in_time' => now(),
            'device_info' => $request->device_info,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Điểm danh thành công',
            'data' => $attendance->load('shift')
        ], 201);
    }

    /**
     * POST /api/attendance/checkout
     * Staff tự check-out (gọi sau khi đã check-in)
     * Tìm bản ghi chấm công mới nhất chưa check-out của user trong ngày hôm nay và cập nhật.
     */
    public function checkout(Request $request)
    {
        $user = $request->user();
        $today = Carbon::today();

        // Tìm bản ghi check-in mới nhất chưa check-out trong ngày
        $latestAttendance = Attendance::where('user_id', $user->id)
            ->whereDate('check_in_time', $today)
            ->whereNull('check_out_time')
            ->latest('check_in_time')
            ->first();

        if (!$latestAttendance) {
            return response()->json([
                'status' => 'error',
                'message' => 'Không tìm thấy bản ghi check-in trong ngày hôm nay hoặc bạn đã check-out rồi.'
            ], 404);
        }

        $checkOutTime = now();
        $workHours = $checkOutTime->diffInHours($latestAttendance->check_in_time, true);

        // BỔ SUNG (không thay thế code cũ): Tính giờ làm chính xác theo phút
        $workHours = $checkOutTime->diffInMinutes($latestAttendance->check_in_time, true) / 60;

        $latestAttendance->update([
            'check_out_time' => $checkOutTime,
            'work_hours' => round($workHours, 2)
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Check-out thành công',
            'data' => [
                'attendance_id' => $latestAttendance->id,
                'user_id' => $user->id,
                'user_name' => $user->name,
                'check_in_time' => $latestAttendance->check_in_time->format('H:i:s'),
                'check_out_time' => $checkOutTime->format('H:i:s'),
                'work_hours' => round($workHours, 2),
                'work_hours_formatted' => floor($workHours) . ' giờ ' . round(($workHours - floor($workHours)) * 60) . ' phút'
            ]
        ], 200);
    }
}
