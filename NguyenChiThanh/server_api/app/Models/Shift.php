<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Shift extends Model
{
    use HasFactory;

    protected $fillable = [
        'name',
        'start_time',
        'end_time',
        'code',
        'latitude',
        'longitude',
        'radius',
    ];

    /**
     * Relationship: Shift có nhiều attendances
     */
    public function attendances()
    {
        return $this->hasMany(Attendance::class);
    }

    /**
     * Tính khoảng cách giữa 2 tọa độ GPS (Haversine Formula)
     * @param float $userLat Vĩ độ người dùng
     * @param float $userLng Kinh độ người dùng
     * @return float Khoảng cách tính bằng mét
     */
    public function calculateDistance($userLat, $userLng)
    {
        $earthRadius = 6371000; // Bán kính trái đất (mét)

        $latFrom = deg2rad($this->latitude);
        $lonFrom = deg2rad($this->longitude);
        $latTo = deg2rad($userLat);
        $lonTo = deg2rad($userLng);

        $latDelta = $latTo - $latFrom;
        $lonDelta = $lonTo - $lonFrom;

        $a = sin($latDelta / 2) * sin($latDelta / 2) +
             cos($latFrom) * cos($latTo) *
             sin($lonDelta / 2) * sin($lonDelta / 2);

        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return $earthRadius * $c; // Khoảng cách mét
    }
}
