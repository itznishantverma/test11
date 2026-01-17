import { Controller, Post, Get, Body, UseGuards, HttpCode, HttpStatus } from '@nestjs/common';
import { AuthService } from './auth.service';
import { LoginDto } from './dto/login.dto';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { AuthUser } from './decorators/auth-user.decorator';
import { Public } from './decorators/public.decorator';
import { JwtPayload } from '../common/types/user.types';

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Public()
  @Post('login')
  @HttpCode(HttpStatus.OK)
  async login(@Body() loginDto: LoginDto) {
    return await this.authService.login(loginDto);
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(@AuthUser() user: JwtPayload) {
    const userInfo = await this.authService.getCurrentUser(user.sub);
    return {
      success: true,
      data: userInfo,
      timestamp: new Date().toISOString(),
    };
  }

  @Post('refresh')
  @UseGuards(JwtAuthGuard)
  async refresh(@AuthUser() user: JwtPayload) {
    const token = await this.authService.refreshToken(user.sub);
    return {
      success: true,
      data: token,
      timestamp: new Date().toISOString(),
    };
  }

  @Post('logout')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  async logout() {
    const result = await this.authService.logout('');
    return {
      success: true,
      data: result,
      timestamp: new Date().toISOString(),
    };
  }
}
