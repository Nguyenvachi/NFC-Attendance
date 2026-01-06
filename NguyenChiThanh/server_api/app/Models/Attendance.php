<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Attendance extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'shift_id',
        'check_in_time',
        'check_out_time',
        'work_hours',
        'device_info',
    ];

    // BỔ SUNG: cast datetime để controller có thể dùng ->format() an toàn
    protected $casts = [
        'check_in_time' => 'datetime',
        'check_out_time' => 'datetime',
    ];

    /**
     * Relationship: Attendance thuộc về User
     */
    public function user()
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Relationship: Attendance thuộc về Shift
     */
    public function shift()
    {
        return $this->belongsTo(Shift::class);
    }
}
