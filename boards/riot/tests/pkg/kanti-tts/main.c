/*
 * SPDX-FileCopyrightText: 2026 Kanti AI
 * SPDX-License-Identifier: LGPL-2.1-only
 */

/**
 * @ingroup     tests
 * @{
 *
 * @file
 * @brief       Tests for the Kanti text to speech package
 *
 * @author      Kanti AI <desk@kantiai.com>
 *
 * @}
 */

#include <stdint.h>

#include "container.h"
#include "embUnit.h"
#include "kanti.h"

static const struct {
    const char *text;
    size_t samples;
    uint32_t hash; /* FNV-1a over all samples */
} _reference[] = {
    { "Does anyone have a feel for how much of it is still relevant?",
      74112, 1799406698U },
    { "How often do you check the mail?",
      48384, 3037528802U },
    { "Room 14 is free from 3:15 until 4:45 this afternoon.",
      110976, 4142620227U }
};

static int _hash(const int16_t *samples, size_t count, void *arg)
{
    uint32_t *hash = arg;

    for (size_t i = 0; i < count; i++) {
        uint16_t sample = samples[i];
        *hash = (*hash ^ (sample & 0xff)) * 16777619U;
        *hash = (*hash ^ (sample >> 8)) * 16777619U;
    }
    return 0;
}

static void test_reference(void)
{
    for (size_t i = 0; i < ARRAY_SIZE(_reference); i++) {
        uint32_t hash = 2166136261U;
        kanti_result res = kanti_stream(_reference[i].text, KANTI_SEED, _hash, &hash);

        TEST_ASSERT_EQUAL_INT(KANTI_OK, res.status);
        TEST_ASSERT(res.count == _reference[i].samples);
        TEST_ASSERT(hash == _reference[i].hash);
    }
}

static void test_errors(void)
{
    static int16_t small[10];

    TEST_ASSERT_EQUAL_INT(KANTI_EMPTY, kanti_say("  ", KANTI_SEED, small, 10).status);
    TEST_ASSERT_EQUAL_INT(KANTI_NO_SPACE, kanti_say("Hello.", KANTI_SEED, small, 10).status);
}

static Test *tests_kanti_tts(void)
{
    EMB_UNIT_TESTFIXTURES(fixtures) {
        new_TestFixture(test_reference),
        new_TestFixture(test_errors),
    };

    EMB_UNIT_TESTCALLER(tests, NULL, NULL, fixtures);
    return (Test *)&tests;
}

int main(void)
{
    TESTS_START();
    TESTS_RUN(tests_kanti_tts());
    TESTS_END();
    return 0;
}
