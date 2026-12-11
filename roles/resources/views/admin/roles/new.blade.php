@extends('layouts.admin')

@section('title')
    Buat Role
@endsection

@section('content-header')
    <h1>Buat Role<small>Tambahkan tingkatan akses administrator baru.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li><a href="{{ route('admin.roles') }}">Roles</a></li>
        <li class="active">Buat</li>
    </ol>
@endsection

@section('content')
<div class="row">
    <div class="col-md-6">
        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title">Detail Role</h3>
            </div>
            <form action="{{ route('admin.roles.new') }}" method="POST">
                {{ csrf_field() }}
                <div class="box-body">
                    <div class="form-group">
                        <label for="name" class="control-label">Nama Role</label>
                        <input type="text" id="name" name="name" class="form-control" value="{{ old('name') }}" required>
                    </div>
                    <div class="form-group">
                        <label for="level" class="control-label">Level Akses</label>
                        <input type="number" id="level" name="level" class="form-control" min="1" value="{{ old('level') }}" required>
                        <p class="text-muted">Role panel sudah tetap 5 level. Halaman ini hanya untuk assign user ke role yang ada.</p>
                    </div>
                </div>
                <div class="box-footer">
                    <a href="{{ route('admin.roles') }}" class="btn btn-default">Batal</a>
                    <button type="submit" class="btn btn-primary pull-right">Buat Role</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
