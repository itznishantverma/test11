import { Controller, Get } from '@nestjs/common';
import { Public } from './auth/decorators/public.decorator';

@Controller()
export class AppController {
  @Public()
  @Get()
  healthCheck() {
    return {
      success: true,
      message: 'NestJS Backend API is running',
      timestamp: new Date().toISOString(),
    };
  }

  @Public()
  @Get('health')
  detailedHealthCheck() {
    return {
      success: true,
      data: {
        status: 'healthy',
        uptime: process.uptime(),
        timestamp: new Date().toISOString(),
        environment: process.env.NODE_ENV || 'development',
      },
    };
  }
}
