import { Module } from '@nestjs/common';
import { PermissionsService } from './permissions.service';
import { DatabaseModule } from '../database/database.module';

@Module({
  imports: [DatabaseModule],
  providers: [PermissionsService],
  exports: [PermissionsService],
})
export class PermissionsModule {}
