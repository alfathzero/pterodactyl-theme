@extends('layouts.admin')

@section('title')
    Roles
@endsection

@section('content-header')
    <h1>Roles<small>Atur tingkatan akses administrator.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Roles</li>
    </ol>
@endsection

@section('content')
<div class="row">
    <div class="col-xs-12">
        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title">Daftar Role</h3>
                @if(auth()->user()->isMainAdmin())
                    <div class="box-tools">
                        <a href="{{ route('admin.roles.new') }}" class="btn btn-sm btn-primary">Buat Role Baru</a>
                    </div>
                @endif
            </div>
            <div class="box-body table-responsive no-padding">
                <table class="table table-hover">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nama Role</th>
                            <th>Anggota</th>
                            <th>Level</th>
                            <th>Tipe</th>
                            <th></th>
                        </tr>
                    </thead>
                    <tbody>
                        @forelse($roles as $role)
                            <tr>
                                <td><code>{{ $role->id }}</code></td>
                                <td><a href="{{ route('admin.roles.view', $role->id) }}">{{ $role->name }}</a></td>
                                <td><span class="label label-primary">{{ $role->users_count }} User</span></td>
                                <td><span class="label label-default">Level {{ $role->level }}</span></td>
                                <td>
                                    @if($role->isSystem())
                                        <span class="label label-info"><i class="fa fa-lock"></i> Default</span>
                                    @else
                                        <span class="label label-success">Custom</span>
                                    @endif
                                </td>
                                <td class="text-right">
                                    <a href="{{ route('admin.roles.view', $role->id) }}" class="btn btn-xs btn-primary">
                                        <i class="fa fa-eye"></i> Lihat
                                    </a>
                                </td>
                            </tr>
                        @empty
                            <tr><td colspan="6" class="text-center text-muted">Belum ada role yang bisa Anda lihat.</td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>
@endsection
