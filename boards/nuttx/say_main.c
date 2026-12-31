/****************************************************************************
 * apps/audioutils/kantitts/say_main.c
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * Licensed to the Apache Software Foundation (ASF) under one or more
 * contributor license agreements.  See the NOTICE file distributed with
 * this work for additional information regarding copyright ownership.  The
 * ASF licenses this file to you under the Apache License, Version 2.0 (the
 * "License"); you may not use this file except in compliance with the
 * License.  You may obtain a copy of the License at
 *
 *   http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
 * WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.  See the
 * License for the specific language governing permissions and limitations
 * under the License.
 *
 ****************************************************************************/

/****************************************************************************
 * Included Files
 ****************************************************************************/

#include <nuttx/config.h>

#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "kanti.h"

/****************************************************************************
 * Private Types
 ****************************************************************************/

struct wav_header_s
{
  char     riff[4];
  uint32_t riffsize;
  char     wavefmt[8];
  uint32_t fmtsize;
  uint16_t format;
  uint16_t channels;
  uint32_t samplerate;
  uint32_t byterate;
  uint16_t blockalign;
  uint16_t bitspersample;
  char     data[4];
  uint32_t datasize;
};

/****************************************************************************
 * Private Functions
 ****************************************************************************/

/****************************************************************************
 * Name: write_header
 ****************************************************************************/

static int write_header(FAR FILE *file, uint32_t datasize)
{
  struct wav_header_s header;

  memcpy(header.riff, "RIFF", 4);
  memcpy(header.wavefmt, "WAVEfmt ", 8);
  memcpy(header.data, "data", 4);

  header.riffsize      = datasize + sizeof(header) - 8;
  header.fmtsize       = 16;
  header.format        = 1;
  header.channels      = 1;
  header.samplerate    = KANTI_SAMPLE_RATE;
  header.byterate      = KANTI_SAMPLE_RATE * sizeof(int16_t);
  header.blockalign    = sizeof(int16_t);
  header.bitspersample = 16;
  header.datasize      = datasize;

  return fwrite(&header, sizeof(header), 1, file) == 1 ? 0 : -EIO;
}

/****************************************************************************
 * Name: write_samples
 *
 * Description:
 *   Called by the voice with each block of up to 192 new samples.
 *
 ****************************************************************************/

static int write_samples(FAR const int16_t *samples, size_t count,
                         FAR void *arg)
{
  return fwrite(samples, sizeof(*samples), count, arg) != count;
}

/****************************************************************************
 * Public Functions
 ****************************************************************************/

/****************************************************************************
 * Name: main
 ****************************************************************************/

int main(int argc, FAR char *argv[])
{
  kanti_result result;
  FAR FILE *file;
  int ret;

  if (argc != 3)
    {
      fprintf(stderr, "Usage: %s FILE.wav \"TEXT\"\n", argv[0]);
      return 1;
    }

  file = fopen(argv[1], "wb");
  if (file == NULL)
    {
      fprintf(stderr, "say: cannot write %s: %d\n", argv[1], errno);
      return 1;
    }

  /* The size is known only after the last sample */

  ret = write_header(file, 0);
  if (ret == 0)
    {
      result = kanti_stream(argv[2], KANTI_SEED, write_samples, file);
      if (result.status != KANTI_OK)
        {
          fprintf(stderr, "say: no speech, status %d\n",
                  (int)result.status);
          ret = -EIO;
        }
      else if (fseek(file, 0, SEEK_SET) != 0)
        {
          ret = -EIO;
        }
      else
        {
          ret = write_header(file, result.count * sizeof(int16_t));
        }
    }

  if (fclose(file) != 0 || ret != 0)
    {
      fprintf(stderr, "say: %s is not complete\n", argv[1]);
      return 1;
    }

  printf("%zu samples\n", result.count);
  return 0;
}
