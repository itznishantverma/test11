import { Controller, Get, Post, Put, Delete, Body, Param, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../../auth/guards/role.guard';
import { PermissionGuard } from '../../auth/guards/permission.guard';
import { AuthUser } from '../../auth/decorators/auth-user.decorator';
import { RequireRole } from '../../auth/decorators/require-role.decorator';
import { RequirePermission } from '../../auth/decorators/require-permission.decorator';
import { JwtPayload } from '../../common/types/user.types';

@Controller('students')
@UseGuards(JwtAuthGuard)
export class StudentsController {
  @Get()
  @UseGuards(RoleGuard)
  @RequireRole('AD', 'P', 'CT', 'T', 'S')
  async getStudents(@AuthUser() user: JwtPayload) {
    return {
      message: 'Students list',
      accessedBy: user.unique_id,
      roles: user.roles.map(r => r.role_code),
    };
  }

  @Get(':id')
  @UseGuards(PermissionGuard)
  @RequirePermission({
    module: 'STU',
    action: 'V',
    fields: ['first_name', 'last_name', 'date_of_birth']
  })
  async getStudent(@Param('id') id: string, @AuthUser() user: JwtPayload) {
    return {
      message: 'Student details',
      studentId: id,
      requestedBy: user.unique_id,
    };
  }

  @Post()
  @UseGuards(PermissionGuard)
  @RequirePermission({
    module: 'STU',
    action: 'A',
    fields: ['first_name', 'last_name', 'date_of_birth', 'email', 'phone']
  })
  async createStudent(@Body() body: any, @AuthUser() user: JwtPayload) {
    return {
      message: 'Student created',
      data: body,
      createdBy: user.unique_id,
    };
  }

  @Put(':id')
  @UseGuards(PermissionGuard)
  @RequirePermission({
    module: 'STU',
    action: 'U',
    fields: ['first_name', 'last_name', 'email', 'phone']
  })
  async updateStudent(@Param('id') id: string, @Body() body: any, @AuthUser() user: JwtPayload) {
    return {
      message: 'Student updated',
      studentId: id,
      data: body,
      updatedBy: user.unique_id,
    };
  }

  @Delete(':id')
  @UseGuards(RoleGuard, PermissionGuard)
  @RequireRole('AD', 'P')
  @RequirePermission({
    module: 'STU',
    action: 'D'
  })
  async deleteStudent(@Param('id') id: string, @AuthUser() user: JwtPayload) {
    return {
      message: 'Student deleted',
      studentId: id,
      deletedBy: user.unique_id,
    };
  }
}
